import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AIInsightsScreen extends StatelessWidget {
  final String semester;

  const AIInsightsScreen({super.key, required this.semester});

  Future<Map<String, dynamic>> analyzeRoomUsage() async {
    // FIX 1: Collection was 'schedule' — must match firestore_service.dart which uses 'schedules'
    final schedule = await FirebaseFirestore.instance
        .collection('schedules')
        .where('semester', isEqualTo: semester)
        .get();

    Map<String, int> roomUsage = {};
    int totalClasses = schedule.docs.length;

    for (var doc in schedule.docs) {
      // FIX 2: Field was doc['room'] — Schedule stores the name as 'roomName'
      final room = doc['roomName'] as String? ?? 'Unknown';
      roomUsage[room] = (roomUsage[room] ?? 0) + 1;
    }

    String mostUsed = '';
    int max = 0;

    roomUsage.forEach((room, count) {
      if (count > max) {
        max = count;
        mostUsed = room;
      }
    });

    return {
      'totalClasses': totalClasses,
      'mostUsedRoom': mostUsed.isEmpty ? 'N/A' : mostUsed,
      'roomUsage': roomUsage,
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: analyzeRoomUsage(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data as Map<String, dynamic>;

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI Room Utilization Insights',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 20),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.class_),
                  title: const Text('Total Classes Scheduled'),
                  subtitle: Text('${data["totalClasses"]}'),
                ),
              ),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.meeting_room),
                  title: const Text('Most Used Room'),
                  subtitle: Text(data['mostUsedRoom']),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Room Usage Breakdown',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              Expanded(
                child: ListView(
                  children: (data['roomUsage'] as Map<String, int>)
                      .entries
                      .map((e) => ListTile(
                    title: Text(e.key),
                    trailing: Text('${e.value} classes'),
                  ))
                      .toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}