import 'package:flutter/material.dart';

class RankingCard extends StatelessWidget {
  final String name;
  final double score;

  const RankingCard({
    super.key,
    required this.name,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    String level = "Low";
    Color color = Colors.red;

    if (score > 70) {
      level = "High";
      color = Colors.green;
    } else if (score > 40) {
      level = "Medium";
      color = Colors.orange;
    }

    return Card(
      margin: const EdgeInsets.all(10),
      elevation: 4,
      child: ListTile(
        title: Text(name),
        subtitle: Text("Score: ${score.toStringAsFixed(1)}"),
        trailing: Text(
          level,
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}