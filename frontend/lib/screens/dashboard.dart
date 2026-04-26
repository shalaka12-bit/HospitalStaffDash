import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';

import '../widgets/analytics_card.dart';
import '../widgets/summary_card.dart';
import '../widgets/usage_chart.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String selectedDistrict = "All";

  double? userLat;
  double? userLng;

  // 📍 GET LOCATION
  Future<void> getUserLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    Position position = await Geolocator.getCurrentPosition();

    setState(() {
      userLat = position.latitude;
      userLng = position.longitude;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Location: $userLat, $userLng")),
    );
  }

  // 🗺 OPEN MAP
  void openMap(double lat, double lng) async {
    final Uri url = Uri.parse(
        "https://www.google.com/maps/search/?api=1&query=$lat,$lng");

    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  // 🏥 NEARBY
  void openNearbyHospitals() async {
    if (userLat == null) return;

    final Uri url = Uri.parse(
        "https://www.google.com/maps/search/hospitals+near+$userLat,$userLng");

    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("ICU Dashboard")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('hospitals')
            .snapshots(),
        builder: (context, snapshot) {

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          // DISTRICTS
          Set<String> districts = {"All"};
          for (var doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            districts.add(data['district'] ?? "Unknown");
          }

          // FILTER
          final filteredDocs = selectedDistrict == "All"
              ? docs
              : docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return data['district'] == selectedDistrict;
                }).toList();

          // SUMMARY
          int totalHospitals = filteredDocs.length;
          int totalPatients = 0;
          double totalIcuUsage = 0;
          double totalOxygenUsage = 0;

          List<Map<String, dynamic>> rankedHospitals = [];

          for (var doc in filteredDocs) {
            final data = doc.data() as Map<String, dynamic>;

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
                (patients * 0.5) +
                (icuAvailable * 0.3) +
                (oxygenAvailable * 0.2);

            rankedHospitals.add({
              "name": data['name'] ?? "Unknown",
              "score": score,
            });
          }

          rankedHospitals
              .sort((a, b) => b['score'].compareTo(a['score']));

          double avgIcuUsage =
              totalHospitals == 0 ? 0 : (totalIcuUsage / totalHospitals) * 100;

          double avgOxygenUsage =
              totalHospitals == 0 ? 0 : (totalOxygenUsage / totalHospitals) * 100;

          return SingleChildScrollView(
            child: Column(
              children: [

                // 📍 LOCATION BUTTONS
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      onPressed: getUserLocation,
                      icon: const Icon(Icons.my_location),
                      label: const Text("Detect Location"),
                    ),
                    ElevatedButton.icon(
                      onPressed: openNearbyHospitals,
                      icon: const Icon(Icons.local_hospital),
                      label: const Text("Nearby"),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // DROPDOWN
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: DropdownButton<String>(
                    value: selectedDistrict,
                    isExpanded: true,
                    items: districts.map((d) {
                      return DropdownMenuItem(
                        value: d,
                        child: Text(d),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setState(() {
                        selectedDistrict = v!;
                      });
                    },
                  ),
                ),

                // SUMMARY
                SummaryCard(
                  totalHospitals: totalHospitals,
                  totalPatients: totalPatients,
                  avgIcuUsage: avgIcuUsage,
                ),

                const SizedBox(height: 10),

                // CHART
                UsageChart(
                  icuUsage: avgIcuUsage,
                  oxygenUsage: avgOxygenUsage,
                ),

                const SizedBox(height: 10),

                // 🏥 RECOMMENDED
                if (rankedHospitals.isNotEmpty)
                  Card(
                    color: Colors.green[100],
                    margin: const EdgeInsets.all(10),
                    child: ListTile(
                      title: const Text("🏥 Recommended Hospital"),
                      subtitle: Text(
                        rankedHospitals[0]['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),

                // LIST
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {

                    final data =
                        filteredDocs[index].data() as Map<String, dynamic>;

                    final name = data['name'] ?? 'Unknown';
                    final district = data['district'] ?? 'Unknown';

                    final icuAvailable = data['icu_available'] ?? 0;
                    final icuTotal = data['icu_total'] ?? 0;

                    final oxygenAvailable = data['oxygen_available'] ?? 0;
                    final oxygenTotal = data['oxygen_total'] ?? 0;

                    final lat = (data['latitude'] ?? 0).toDouble();
                    final lng = (data['longitude'] ?? 0).toDouble();

                    double distance = 0;
                    if (userLat != null && userLng != null) {
                      distance = Geolocator.distanceBetween(
                        userLat!,
                        userLng!,
                        lat,
                        lng,
                      ) / 1000;
                    }

                    return Card(
                      elevation: 5,
                      margin: const EdgeInsets.all(10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ListTile(
                        title: Text("$name ($district)"),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("ICU: $icuAvailable/$icuTotal | Oxygen: $oxygenAvailable/$oxygenTotal"),
                            if (userLat != null)
                              Text("Distance: ${distance.toStringAsFixed(2)} km"),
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