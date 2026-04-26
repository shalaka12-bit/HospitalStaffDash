import 'package:flutter/material.dart';

class OxygenAlert extends StatelessWidget {
  final int oxygenAvailable;

  const OxygenAlert({super.key, required this.oxygenAvailable});

  @override
  Widget build(BuildContext context) {
    if (oxygenAvailable < 3) {
      return Text(
        "⚠ Low Oxygen",
        style: TextStyle(color: Colors.red, fontSize: 18),
      );
    } else {
      return Text(
        "Oxygen Stable",
        style: TextStyle(color: Colors.green),
      );
    }
  }
}