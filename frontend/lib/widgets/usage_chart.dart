import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class UsageChart extends StatelessWidget {
  final double icuUsage;
  final double oxygenUsage;

  const UsageChart({
    super.key,
    required this.icuUsage,
    required this.oxygenUsage,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              "📊 Resource Usage",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  barGroups: [
                    BarChartGroupData(x: 0, barRods: [
                      BarChartRodData(toY: icuUsage),
                    ]),
                    BarChartGroupData(x: 1, barRods: [
                      BarChartRodData(toY: oxygenUsage),
                    ]),
                  ],
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value == 0) return const Text("ICU");
                          if (value == 1) return const Text("Oxygen");
                          return const Text("");
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}