import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../widgets/summary_card.dart';
import '../widgets/usage_chart.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String selectedDistrict = "All";

  double userLat = 19.0760;
  double userLng = 72.8777;

  @override
  void initState() {
    super.initState();
    getCurrentLocation();
  }

  Future<void> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    final position = await Geolocator.getCurrentPosition();

    setState(() {
      userLat = position.latitude;
      userLng = position.longitude;
    });
  }

  String getHospitalName(Map<String, dynamic> data, int index) {
    final keys = ['name', 'Name', 'hospital_name', 'hospital'];

    for (final key in keys) {
      if (data.containsKey(key) && data[key] != null) {
        final value = data[key].toString().trim();
        if (value.isNotEmpty) return value;
      }
    }

    return "Hospital ${index + 1}";
  }

  String getDistrict(Map<String, dynamic> data) {
    final district = data['district']?.toString().trim();
    if (district != null && district.isNotEmpty) {
      return district;
    }
    return "District Pending";
  }

  Future<void> openMap(double lat, double lng) async {
    final Uri url =
        Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng");

    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2) / 1000;
  }

  String predictICUShortage(int icuAvailable, int patients) {
    if (icuAvailable <= 1) {
      return "⚠ Critical shortage expected";
    } else if (patients > icuAvailable * 2) {
      return "⚠ ICU may fill soon";
    } else {
      return "✅ Capacity stable";
    }
  }

  Color getDistrictColor(double usage) {
    if (usage > 80) return Colors.red;
    if (usage > 50) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Smart ICU Dashboard"),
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

          for (var doc in docs) {
            final data = doc.data() as Map<String, dynamic>;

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

          String recommendedHospital = "No Suitable Match";
          double bestScore = -999;

          for (int i = 0; i < filteredDocs.length; i++) {
            final data = filteredDocs[i].data() as Map<String, dynamic>;

            final hospitalName = getHospitalName(data, i);

            int patients = data['patients'] ?? 0;
            int icuAvailable = data['icu_available'] ?? 0;
            int icuTotal = data['icu_total'] ?? 1;
            int oxygenAvailable = data['oxygen_available'] ?? 0;
            int oxygenTotal = data['oxygen_total'] ?? 1;

            double lat = (data['latitude'] ?? 0).toDouble();
            double lng = (data['longitude'] ?? 0).toDouble();

            double distance = calculateDistance(userLat, userLng, lat, lng);

            totalPatients += patients;
            totalIcuUsage += (icuTotal - icuAvailable) / icuTotal;
            totalOxygenUsage += (oxygenTotal - oxygenAvailable) / oxygenTotal;

            double score =
                (icuAvailable * 0.5) +
                (oxygenAvailable * 0.3) -
                (patients * 0.2) -
                (distance * 0.1);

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
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: DropdownButtonFormField<String>(
                    value: selectedDistrict,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: "Filter by District",
                    ),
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

                SizedBox(
                  height: 300,
                  child: Card(
                    margin: const EdgeInsets.all(12),
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: LatLng(userLat, userLng),
                        initialZoom: 11,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.frontend',
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: LatLng(userLat, userLng),
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.person_pin_circle,
                                size: 40,
                                color: Colors.blue,
                              ),
                            ),
                            ...filteredDocs.asMap().entries.map((entry) {
                              final i = entry.key;
                              final data =
                                  entry.value.data() as Map<String, dynamic>;

                              final lat = (data['latitude'] ?? 0).toDouble();
                              final lng = (data['longitude'] ?? 0).toDouble();
                              final name = getHospitalName(data, i);

                              return Marker(
                                point: LatLng(lat, lng),
                                width: 40,
                                height: 40,
                                child: Tooltip(
                                  message: name,
                                  child: Icon(
                                    Icons.local_hospital,
                                    color: name == recommendedHospital
                                        ? Colors.green
                                        : Colors.red,
                                    size: 34,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                Card(
                  color: Colors.green.shade100,
                  margin: const EdgeInsets.all(12),
                  child: ListTile(
                    leading: const Icon(Icons.local_hospital),
                    title: const Text("AI Recommended Hospital"),
                    subtitle: Text(recommendedHospital),
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.all(8),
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
                    leading: Icon(
                      Icons.location_city,
                      color: getDistrictColor(entry.value),
                    ),
                    title: Text(entry.key),
                    subtitle:
                        Text("ICU Usage: ${entry.value.toStringAsFixed(1)}%"),
                  );
                }),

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
                    int patients = data['patients'] ?? 0;

                    double lat = (data['latitude'] ?? 0).toDouble();
                    double lng = (data['longitude'] ?? 0).toDouble();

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
                            Text(predictICUShortage(icuAvailable, patients)),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.navigation),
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