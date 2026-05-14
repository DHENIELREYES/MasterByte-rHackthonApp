// lib/models/subject.dart

import 'package:cloud_firestore/cloud_firestore.dart';

enum SubjectType { lecture, laboratory, hybrid }

class Subject {
  final String id;
  final String code;
  final String name;
  final int units;
  final SubjectType type;
  final int enrolledStudents;
  final String department;
  final bool needsProjector;
  final bool needsLab;

  const Subject({
    required this.id,
    required this.code,
    required this.name,
    required this.units,
    required this.type,
    required this.enrolledStudents,
    required this.department,
    this.needsProjector = false,
    this.needsLab = false,
  });

  Map<String, dynamic> toFirestore() => {
    'code': code,
    'name': name,
    'units': units,
    'type': type.name,
    'enrolledStudents': enrolledStudents,
    'department': department,
    'needsProjector': needsProjector,
    'needsLab': needsLab,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  static Subject fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Subject(
      id: doc.id,
      code: d['code'] as String? ?? '',
      name: d['name'] as String? ?? '',
      units: (d['units'] as num?)?.toInt() ?? 3,
      type: SubjectType.values.firstWhere(
            (e) => e.name == (d['type'] as String? ?? 'lecture'),
        orElse: () => SubjectType.lecture,
      ),
      enrolledStudents: (d['enrolledStudents'] as num?)?.toInt() ?? 0,
      department: d['department'] as String? ?? '',
      needsProjector: d['needsProjector'] as bool? ?? false,
      needsLab: d['needsLab'] as bool? ?? false,
    );
  }
}