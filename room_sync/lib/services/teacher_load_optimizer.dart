import 'package:cloud_firestore/cloud_firestore.dart';

class TeacherLoadOptimizer {
  static const int maxLoad = 24;
  static const int minLoad = 12;

  static Future<List<Map<String, dynamic>>> analyzeTeacherLoad(String semester) async {
    final firestore = FirebaseFirestore.instance;

    // 1. Fetch all teachers (includes those with 0 load)
    final teachersSnapshot = await firestore.collection('teachers').get();

    // FIX 1: Collection was 'schedule' — must be 'schedules' to match firestore_service.dart
    final scheduleSnapshot = await firestore
        .collection('schedules')
        .where('semester', isEqualTo: semester)
        .get();

    // Map teacherId → unit count (initialised to 0 for every teacher)
    final Map<String, int> teacherUnits = {
      for (var doc in teachersSnapshot.docs) doc.id: 0,
    };

    // Map teacherId → display name for the UI tile
    final Map<String, String> teacherNames = {
      for (var doc in teachersSnapshot.docs)
        doc.id: (doc.data()['name'] as String? ?? 'Unknown'),
    };

    // FIX 2: Field was 'hours' — Schedule stores credit units as 'units'
    for (var doc in scheduleSnapshot.docs) {
      final data = doc.data();
      final teacherId = data['teacherId'] as String?;
      final units = (data['units'] as int?) ?? 3;

      if (teacherId != null && teacherUnits.containsKey(teacherId)) {
        teacherUnits[teacherId] = teacherUnits[teacherId]! + units;
      }
    }

    // FIX 3: Output now includes 'teacherName' so the UI tile can display it
    return teacherUnits.entries.map((entry) {
      final units = entry.value;
      String status;
      String suggestion;

      if (units > maxLoad) {
        status = 'Overloaded';
        suggestion = 'Reduce load by ${units - maxLoad} units.';
      } else if (units > 0 && units < minLoad) {
        status = 'Underloaded';
        suggestion = 'Assign ${minLoad - units} additional units.';
      } else if (units == 0) {
        status = 'Unassigned';
        suggestion = 'Teacher has no assigned load.';
      } else {
        status = 'Balanced';
        suggestion = 'Current load is optimal.';
      }

      return {
        'teacherId': entry.key,
        'teacherName': teacherNames[entry.key] ?? 'Unknown',
        'hours': units,
        'status': status,
        'suggestion': suggestion,
      };
    }).toList();
  }
}