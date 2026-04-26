import 'package:flutter/material.dart';

class AnalyticsCard extends StatelessWidget {
  final int patients;
  final int icuAvailable;
  final int icuTotal;
  final int oxygenAvailable;
  final int oxygenTotal;
  final String district;

  const AnalyticsCard({
    super.key,
    required this.patients,
    required this.icuAvailable,
    required this.icuTotal,
    required this.oxygenAvailable,
    required this.oxygenTotal,
    required this.district,
  });

  double get icuUsage =>
      icuTotal == 0 ? 0 : (icuAvailable / icuTotal) * 100;

  double get oxygenUsage =>
      oxygenTotal == 0 ? 0 : (oxygenAvailable / oxygenTotal) * 100;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.all(12),
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // TITLE
            Text(
              "📊 ICU Analytics - $district",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            SizedBox(height: 12),

            // PATIENTS
            Text(
              "👨‍⚕️ Patients: $patients",
              style: TextStyle(fontSize: 16),
            ),

            SizedBox(height: 8),

            // ICU USAGE
            Text(
              "🏥 ICU Usage: ${icuUsage.toStringAsFixed(1)}%",
              style: TextStyle(
                fontSize: 16,
                color: icuUsage >= 80 ? Colors.red : Colors.green,
              ),
            ),

            SizedBox(height: 8),

            // OXYGEN USAGE
            Text(
              "🫁 Oxygen Usage: ${oxygenUsage.toStringAsFixed(1)}%",
              style: TextStyle(
                fontSize: 16,
                color: oxygenUsage >= 80 ? Colors.red : Colors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }
}