import 'package:flutter/material.dart';

class SummaryCard extends StatelessWidget {
  final int totalHospitals;
  final int totalPatients;
  final double avgIcuUsage;

  const SummaryCard({
    super.key,
    required this.totalHospitals,
    required this.totalPatients,
    required this.avgIcuUsage,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(10),
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              "📊 System Overview",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Text("🏥 Hospitals: $totalHospitals"),
            Text("👨‍⚕️ Patients: $totalPatients"),
            Text("📈 Avg ICU Usage: ${avgIcuUsage.toStringAsFixed(1)}%"),
          ],
        ),
      ),
    );
  }
}