// lib/services/firestore_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/room.dart';
import '../models/teacher.dart';
import '../models/subject.dart';
import '../models/schedule.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── Collections ────────────────────────────────────────────────────────────
  CollectionReference get _rooms => _db.collection('rooms');
  CollectionReference get _teachers => _db.collection('teachers');
  CollectionReference get _subjects => _db.collection('subjects');
  CollectionReference get _schedules => _db.collection('schedules');

  // ══════════════════════════════════════════════════════════════════════════
  // ROOMS
  // ══════════════════════════════════════════════════════════════════════════

  Stream<List<Room>> streamRooms() => _rooms
      .orderBy('building')
      .snapshots()
      .map((s) => s.docs.map(Room.fromFirestore).toList());

  Future<List<Room>> getRooms() async {
    final snap = await _rooms.orderBy('name').get();
    return snap.docs.map(Room.fromFirestore).toList();
  }

  Future<String> addRoom(Room room) async {
    final ref = await _rooms.add(room.toFirestore());
    return ref.id;
  }

  Future<void> updateRoom(Room room) =>
      _rooms.doc(room.id).update(room.toFirestore());

  Future<void> deleteRoom(String id) => _rooms.doc(id).delete();

  /// Returns rooms that are free for a given time slot (no schedule entry)
  Future<List<Room>> getAvailableRooms({
    required String day,
    required String startTime,
    required String endTime,
    required String semester,
    String? excludeScheduleId,
  }) async {
    final allRooms = await getRooms();
    final bookedSnap = await _schedules
        .where('semester', isEqualTo: semester)
        .where('timeSlot.day', isEqualTo: day)
        .get();

    final bookedRoomIds = bookedSnap.docs
        .where((d) => d.id != excludeScheduleId)
        .where((d) {
          final ts = (d.data() as Map)['timeSlot'] as Map;
          return _timesOverlap(
              ts['startTime'], ts['endTime'], startTime, endTime);
        })
        .map((d) => (d.data() as Map)['roomId'] as String)
        .toSet();

    return allRooms.where((r) => !bookedRoomIds.contains(r.id)).toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TEACHERS
  // ══════════════════════════════════════════════════════════════════════════

  Stream<List<Teacher>> streamTeachers() => _teachers
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map(Teacher.fromFirestore).toList());

  Future<List<Teacher>> getTeachers() async {
    final snap = await _teachers.orderBy('name').get();
    return snap.docs.map(Teacher.fromFirestore).toList();
  }

  Future<String> addTeacher(Teacher teacher) async {
    final ref = await _teachers.add(teacher.toFirestore());
    return ref.id;
  }

  Future<void> updateTeacher(Teacher teacher) =>
      _teachers.doc(teacher.id).update(teacher.toFirestore());

  Future<void> deleteTeacher(String id) => _teachers.doc(id).delete();

  Future<void> updateTeacherUnits(String teacherId, int units) =>
      _teachers.doc(teacherId).update({'totalUnits': units});

  // ══════════════════════════════════════════════════════════════════════════
  // SUBJECTS
  // ══════════════════════════════════════════════════════════════════════════

  Stream<List<Subject>> streamSubjects() => _subjects
      .orderBy('code')
      .snapshots()
      .map((s) => s.docs.map(Subject.fromFirestore).toList());

  Future<List<Subject>> getSubjects() async {
    final snap = await _subjects.orderBy('code').get();
    return snap.docs.map(Subject.fromFirestore).toList();
  }

  Future<String> addSubject(Subject subject) async {
    final ref = await _subjects.add(subject.toFirestore());
    return ref.id;
  }

  Future<void> updateSubject(Subject subject) =>
      _subjects.doc(subject.id).update(subject.toFirestore());

  Future<void> deleteSubject(String id) => _subjects.doc(id).delete();

  // ══════════════════════════════════════════════════════════════════════════
  // SCHEDULES
  // ══════════════════════════════════════════════════════════════════════════

  Stream<List<Schedule>> streamSchedules({String? semester}) {
    Query q = _schedules.orderBy('timeSlot.day');
    if (semester != null) q = q.where('semester', isEqualTo: semester);
    return q.snapshots().map((s) => s.docs.map(Schedule.fromFirestore).toList());
  }

  Stream<List<Schedule>> streamSchedulesByTeacher(
          String teacherId, String semester) =>
      _schedules
          .where('teacherId', isEqualTo: teacherId)
          .where('semester', isEqualTo: semester)
          .snapshots()
          .map((s) => s.docs.map(Schedule.fromFirestore).toList());

  Stream<List<Schedule>> streamSchedulesByRoom(
          String roomId, String semester) =>
      _schedules
          .where('roomId', isEqualTo: roomId)
          .where('semester', isEqualTo: semester)
          .snapshots()
          .map((s) => s.docs.map(Schedule.fromFirestore).toList());

  Future<String> addSchedule(Schedule schedule) async {
    final ref = await _schedules.add(schedule.toFirestore());
    // Update teacher total units
    await _recalcTeacherUnits(schedule.teacherId, schedule.semester);
    return ref.id;
  }

  Future<void> updateSchedule(Schedule schedule) async {
    await _schedules.doc(schedule.id).update(schedule.toFirestore());
    await _recalcTeacherUnits(schedule.teacherId, schedule.semester);
  }

  Future<void> deleteSchedule(String id, String teacherId, String semester) async {
    await _schedules.doc(id).delete();
    await _recalcTeacherUnits(teacherId, semester);
  }

  Future<void> _recalcTeacherUnits(String teacherId, String semester) async {
    final snap = await _schedules
        .where('teacherId', isEqualTo: teacherId)
        .where('semester', isEqualTo: semester)
        .get();
    final total = snap.docs.fold<int>(
        0, (sum, d) => sum + ((d.data() as Map)['units'] as int? ?? 0));
    await updateTeacherUnits(teacherId, total);
  }

  // ══════════════════════════════════════════════════════════════════════════
  // CONFLICT DETECTION
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<ConflictInfo>> detectConflicts(String semester) async {
    final snap = await _schedules
        .where('semester', isEqualTo: semester)
        .get();
    final schedules = snap.docs.map(Schedule.fromFirestore).toList();
    final conflicts = <ConflictInfo>[];

    for (int i = 0; i < schedules.length; i++) {
      for (int j = i + 1; j < schedules.length; j++) {
        final a = schedules[i];
        final b = schedules[j];

        if (a.timeSlot.day != b.timeSlot.day) continue;
        if (!_timesOverlap(a.timeSlot.startTime, a.timeSlot.endTime,
            b.timeSlot.startTime, b.timeSlot.endTime)) continue;

        if (a.roomId == b.roomId) {
          conflicts.add(ConflictInfo(
            type: ConflictType.roomDoubleBooked,
            scheduleA: a,
            scheduleB: b,
            description:
                'Room ${a.roomName} is double-booked on ${a.timeSlot.day} '
                '${a.timeSlot.startTime}–${a.timeSlot.endTime}',
          ));
        }

        if (a.teacherId == b.teacherId) {
          conflicts.add(ConflictInfo(
            type: ConflictType.teacherDoubleBooked,
            scheduleA: a,
            scheduleB: b,
            description:
                '${a.teacherName} is double-booked on ${a.timeSlot.day} '
                '${a.timeSlot.startTime}–${a.timeSlot.endTime}',
          ));
        }
      }
    }

    return conflicts;
  }

  /// Auto-match: find best room + teacher for a subject + time slot
  Future<AutoMatchResult> autoMatch({
    required Subject subject,
    required TimeSlot timeSlot,
    required String semester,
  }) async {
    final teachers = await getTeachers();
    final availableRooms = await getAvailableRooms(
      day: timeSlot.day,
      startTime: timeSlot.startTime,
      endTime: timeSlot.endTime,
      semester: semester,
    );

    // Filter rooms by subject requirements
    final suitableRooms = availableRooms.where((r) {
      if (subject.needsLab && !r.isLab) return false;
      if (subject.needsProjector && !r.hasProjector) return false;
      if (r.capacity < subject.enrolledStudents) return false;
      return true;
    }).toList();

    // Filter teachers by expertise and availability
    final bookedTeacherSnap = await _schedules
        .where('semester', isEqualTo: semester)
        .where('timeSlot.day', isEqualTo: timeSlot.day)
        .get();

    final bookedTeacherIds = bookedTeacherSnap.docs
        .where((d) {
          final ts = (d.data() as Map)['timeSlot'] as Map;
          return _timesOverlap(ts['startTime'], ts['endTime'],
              timeSlot.startTime, timeSlot.endTime);
        })
        .map((d) => (d.data() as Map)['teacherId'] as String)
        .toSet();

    final suitableTeachers = teachers.where((t) {
      if (bookedTeacherIds.contains(t.id)) return false;
      if (!t.expertise.contains(subject.code)) return false;
      // Check teacher availability matches time slot
      return t.availability.any((a) =>
          a.day == timeSlot.day &&
          _timesOverlap(
              a.startTime, a.endTime, timeSlot.startTime, timeSlot.endTime));
    }).toList();

    return AutoMatchResult(
      suitableRooms: suitableRooms,
      suitableTeachers: suitableTeachers,
    );
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────

  bool _timesOverlap(
      String start1, String end1, String start2, String end2) {
    final s1 = _toMinutes(start1);
    final e1 = _toMinutes(end1);
    final s2 = _toMinutes(start2);
    final e2 = _toMinutes(end2);
    return s1 < e2 && s2 < e1;
  }

  int _toMinutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SEED DATA (run once)
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> seedSampleData() async {
    final batch = _db.batch();

    // Rooms
    final rooms = [
      {'name': 'Room 101', 'capacity': 40, 'type': 'lecture', 'hasProjector': true, 'hasAC': true, 'isLab': false, 'building': 'Main', 'floor': 1, 'isAvailable': true},
      {'name': 'Room 102', 'capacity': 35, 'type': 'lecture', 'hasProjector': true, 'hasAC': false, 'isLab': false, 'building': 'Main', 'floor': 1, 'isAvailable': true},
      {'name': 'CL Lab 1', 'capacity': 30, 'type': 'laboratory', 'hasProjector': true, 'hasAC': true, 'isLab': true, 'building': 'Annex', 'floor': 2, 'isAvailable': true},
      {'name': 'CL Lab 2', 'capacity': 25, 'type': 'laboratory', 'hasProjector': true, 'hasAC': true, 'isLab': true, 'building': 'Annex', 'floor': 2, 'isAvailable': true},
      {'name': 'Seminar Hall A', 'capacity': 20, 'type': 'seminar', 'hasProjector': true, 'hasAC': true, 'isLab': false, 'building': 'Main', 'floor': 3, 'isAvailable': true},
    ];
    for (final r in rooms) {
      batch.set(_rooms.doc(), {...r, 'updatedAt': FieldValue.serverTimestamp()});
    }

    await batch.commit();
  }
}

// ─── Result classes ──────────────────────────────────────────────────────────

enum ConflictType { roomDoubleBooked, teacherDoubleBooked }

class ConflictInfo {
  final ConflictType type;
  final Schedule scheduleA;
  final Schedule scheduleB;
  final String description;

  ConflictInfo({
    required this.type,
    required this.scheduleA,
    required this.scheduleB,
    required this.description,
  });
}

class AutoMatchResult {
  final List<Room> suitableRooms;
  final List<Teacher> suitableTeachers;

  AutoMatchResult({
    required this.suitableRooms,
    required this.suitableTeachers,
  });

  bool get hasMatches =>
      suitableRooms.isNotEmpty && suitableTeachers.isNotEmpty;
}
