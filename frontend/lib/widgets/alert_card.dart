import 'package:flutter/material.dart';

class AlertCard extends StatelessWidget {
  final int oxygenAvailable;
  final int icuAvailable;
  final int icuTotal;
  final String hospitalName;

  const AlertCard({
    super.key,
    required this.oxygenAvailable,
    required this.icuAvailable,
    required this.icuTotal,
    required this.hospitalName,
  });

  @override
  Widget build(BuildContext context) {
    final icuUsed = icuTotal - icuAvailable;
    final load = icuTotal == 0 ? 0 : icuUsed / icuTotal;

    List<Widget> alerts = [];

    if (oxygenAvailable < 3) {
      alerts.add(const Text(
        "⚠ Low Oxygen",
        style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
      ));
    }

    if (load > 0.8) {
      alerts.add(const Text(
        "🚨 ICU Overloaded",
        style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
      ));
    }

    if (alerts.isEmpty) {
      return const Text(
        "✅ Stable",
        style: TextStyle(color: Colors.green),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: alerts,
    );
  }
}