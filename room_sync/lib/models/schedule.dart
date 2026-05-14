// lib/models/schedule.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'time_slot.dart';

export 'time_slot.dart'; // re-export so existing imports of schedule.dart still resolve TimeSlot

class Schedule {
  final String id;
  final String subjectId;
  final String subjectCode;
  final String subjectName;
  final String teacherId;
  final String teacherName;
  final String roomId;
  final String roomName;
  final TimeSlot timeSlot;
  final String semester;
  final int units;
  final bool hasConflict;

  const Schedule({
    required this.id,
    required this.subjectId,
    required this.subjectCode,
    required this.subjectName,
    required this.teacherId,
    required this.teacherName,
    required this.roomId,
    required this.roomName,
    required this.timeSlot,
    required this.semester,
    required this.units,
    this.hasConflict = false,
  });

  Map<String, dynamic> toFirestore() => {
    'subjectId': subjectId,
    'subjectCode': subjectCode,
    'subjectName': subjectName,
    'teacherId': teacherId,
    'teacherName': teacherName,
    'roomId': roomId,
    'roomName': roomName,
    'timeSlot': timeSlot.toMap(),
    'semester': semester,
    'units': units,
    'hasConflict': hasConflict,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  static Schedule fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    final tsMap = d['timeSlot'] as Map<String, dynamic>? ?? {};
    return Schedule(
      id: doc.id,
      subjectId: d['subjectId'] as String? ?? '',
      subjectCode: d['subjectCode'] as String? ?? '',
      subjectName: d['subjectName'] as String? ?? '',
      teacherId: d['teacherId'] as String? ?? '',
      teacherName: d['teacherName'] as String? ?? '',
      roomId: d['roomId'] as String? ?? '',
      roomName: d['roomName'] as String? ?? '',
      timeSlot: TimeSlot.fromMap(tsMap),
      semester: d['semester'] as String? ?? '',
      units: (d['units'] as num?)?.toInt() ?? 3,
      hasConflict: d['hasConflict'] as bool? ?? false,
    );
  }
}