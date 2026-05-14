import 'package:flutter/material.dart';
import '../theme.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("AI Room Insights")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildInsightCard(
            title: "Peak Usage Detected",
            description: "Room 302 is reaching 95% capacity between 10:00 AM - 12:00 PM.",
            icon: Icons.warning_amber_rounded,
            color: AppTheme.warning,
          ),
          const SizedBox(height: 10),
          _buildInsightCard(
            title: "Optimization Opportunity",
            description: "Room 105 is underutilized. Consider moving smaller classes here.",
            icon: Icons.lightbulb_outline_rounded,
            color: AppTheme.secondary,
          ),
        ],
      ),
    );
  }

  Widget _buildInsightCard({required String title, required String description, required IconData icon, required Color color}) {
    return Card(
      color: AppTheme.cardBg,
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(description),
      ),
    );
  }
}