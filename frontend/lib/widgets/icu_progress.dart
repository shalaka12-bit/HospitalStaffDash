import 'package:flutter/material.dart';

class ICUProgress extends StatelessWidget {
  final int icuAvailable;
  final int icuTotal;

  const ICUProgress({
    super.key,
    required this.icuAvailable,
    required this.icuTotal,
  });

  @override
  Widget build(BuildContext context) {
    final used = icuTotal - icuAvailable;
    final percent = icuTotal == 0 ? 0.0 : (used / icuTotal).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("ICU Usage: ${(percent * 100).toStringAsFixed(1)}%"),
        const SizedBox(height: 5),
        LinearProgressIndicator(
          value: percent,
          color: percent > 0.8 ? Colors.red : Colors.green,
          backgroundColor: Colors.grey[300],
        ),
      ],
    );
  }
}