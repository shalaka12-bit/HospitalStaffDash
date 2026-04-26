import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/summary_card.dart';
import '../widgets/usage_chart.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String selectedDistrict = "All";

  /// Safe hospital name
  String getHospitalName(Map<String, dynamic> data, int index) {
    final keys = ['name', 'Name', 'hospital_name', 'hospital'];

    for (final key in keys) {
      if (data.containsKey(key) && data[key] != null) {
        final value = data[key].toString().trim();
        if (value.isNotEmpty) {
          return value;
        }
      }
    }

    return "Hospital ${index + 1}";
  }

  /// Safe district
  String getDistrict(Map<String, dynamic> data) {
    final district = data['district']?.toString().trim();

    if (district != null && district.isNotEmpty) {
      return district;
    }

    return "District Not Assigned";
  }

  Future<void> openMap(double lat, double lng) async {
    final Uri url =
        Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng");

    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("ICU Dashboard"),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('hospitals').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          Set<String> districts = {"All"};
          Map<String, double> districtUsage = {};

          for (int i = 0; i < docs.length; i++) {
            final data = docs[i].data() as Map<String, dynamic>;

            final district = getDistrict(data);

            int icuTotal = data['icu_total'] ?? 1;
            int icuAvailable = data['icu_available'] ?? 0;

            double usage = ((icuTotal - icuAvailable) / icuTotal) * 100;

            districts.add(district);

            districtUsage[district] =
                ((districtUsage[district] ?? 0) + usage) / 2;
          }

          final filteredDocs = selectedDistrict == "All"
              ? docs
              : docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return getDistrict(data) == selectedDistrict;
                }).toList();

          int totalHospitals = filteredDocs.length;
          int totalPatients = 0;
          double totalIcuUsage = 0;
          double totalOxygenUsage = 0;

          String recommendedHospital = "Best Available Hospital";
          double bestScore = -1;

          for (int i = 0; i < filteredDocs.length; i++) {
            final data = filteredDocs[i].data() as Map<String, dynamic>;

            final hospitalName = getHospitalName(data, i);

            int patients = data['patients'] ?? 0;
            int icuAvailable = data['icu_available'] ?? 0;
            int icuTotal = data['icu_total'] ?? 1;
            int oxygenAvailable = data['oxygen_available'] ?? 0;
            int oxygenTotal = data['oxygen_total'] ?? 1;

            totalPatients += patients;

            double icuUsage = (icuTotal - icuAvailable) / icuTotal;
            double oxygenUsage =
                (oxygenTotal - oxygenAvailable) / oxygenTotal;

            totalIcuUsage += icuUsage;
            totalOxygenUsage += oxygenUsage;

            double score =
                (icuAvailable * 0.5) +
                (oxygenAvailable * 0.3) -
                (patients * 0.2);

            if (score > bestScore) {
              bestScore = score;
              recommendedHospital = hospitalName;
            }
          }

          double avgIcuUsage =
              totalHospitals == 0 ? 0 : (totalIcuUsage / totalHospitals) * 100;

          double avgOxygenUsage =
              totalHospitals == 0 ? 0 : (totalOxygenUsage / totalHospitals) * 100;

          return SingleChildScrollView(
            child: Column(
              children: [
                /// District filter
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: DropdownButtonFormField<String>(
                    value: selectedDistrict,
                    items: districts.map((district) {
                      return DropdownMenuItem(
                        value: district,
                        child: Text(district),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedDistrict = value!;
                      });
                    },
                  ),
                ),

                SummaryCard(
                  totalHospitals: totalHospitals,
                  totalPatients: totalPatients,
                  avgIcuUsage: avgIcuUsage,
                ),

                UsageChart(
                  icuUsage: avgIcuUsage,
                  oxygenUsage: avgOxygenUsage,
                ),

                /// Recommended hospital
                Card(
                  color: Colors.green.shade100,
                  margin: const EdgeInsets.all(12),
                  child: ListTile(
                    leading: const Icon(Icons.local_hospital),
                    title: const Text("Recommended Hospital"),
                    subtitle: Text(recommendedHospital),
                  ),
                ),

                /// District tracking
                const Padding(
                  padding: EdgeInsets.all(10),
                  child: Text(
                    "District ICU Tracking",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                ...districtUsage.entries.map((entry) {
                  return ListTile(
                    leading: const Icon(Icons.location_city),
                    title: Text(entry.key),
                    subtitle:
                        Text("ICU Usage: ${entry.value.toStringAsFixed(1)}%"),
                  );
                }),

                const Divider(),

                /// Hospital list
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    final data =
                        filteredDocs[index].data() as Map<String, dynamic>;

                    final name = getHospitalName(data, index);
                    final district = getDistrict(data);

                    int icuAvailable = data['icu_available'] ?? 0;
                    int icuTotal = data['icu_total'] ?? 1;
                    int oxygenAvailable = data['oxygen_available'] ?? 0;
                    int oxygenTotal = data['oxygen_total'] ?? 0;

                    double lat = (data['latitude'] ?? 0).toDouble();
                    double lng = (data['longitude'] ?? 0).toDouble();

                    double load = (icuTotal - icuAvailable) / icuTotal;
                    bool overloaded = load > 0.8;

                    return Card(
                      margin: const EdgeInsets.all(10),
                      child: ListTile(
                        title: Text(name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("📍 $district"),
                            Text("🛏 ICU: $icuAvailable / $icuTotal"),
                            Text("🫁 Oxygen: $oxygenAvailable / $oxygenTotal"),
                            Text(
                              overloaded
                                  ? "🚨 High ICU Load"
                                  : "✅ Stable Capacity",
                              style: TextStyle(
                                color: overloaded
                                    ? Colors.red
                                    : Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.map),
                          onPressed: () => openMap(lat, lng),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}