// lib/models/teacher.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'time_slot.dart';

class Teacher {
  final String id;
  final String name;
  final String email;
  final String department;
  final List<String> expertise;
  final List<TimeSlot> availability;
  final int totalUnits;

  const Teacher({
    required this.id,
    required this.name,
    required this.email,
    required this.department,
    required this.expertise,
    required this.availability,
    this.totalUnits = 0,
  });

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'email': email,
    'department': department,
    'expertise': expertise,
    'availability': availability
        .map((a) => {
      'day': a.day,
      'startTime': a.startTime,
      'endTime': a.endTime,
    })
        .toList(),
    'totalUnits': totalUnits,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  static Teacher fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;

    final rawAvail = d['availability'] as List<dynamic>? ?? [];
    final availability = rawAvail
        .map((e) {
      final m = e as Map<String, dynamic>;
      return TimeSlot(
        day: m['day'] as String? ?? '',
        startTime: m['startTime'] as String? ?? '',
        endTime: m['endTime'] as String? ?? '',
      );
    })
        .toList();

    return Teacher(
      id: doc.id,
      name: d['name'] as String? ?? '',
      email: d['email'] as String? ?? '',
      department: d['department'] as String? ?? '',
      expertise: List<String>.from(d['expertise'] as List? ?? []),
      availability: availability,
      totalUnits: (d['totalUnits'] as num?)?.toInt() ?? 0,
    );
  }
}