// lib/screens/schedule_screen.dart

import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/schedule.dart';
import '../models/teacher.dart';
import '../models/subject.dart';
import '../models/room.dart';
import '../theme.dart';
import '../widgets/stat_card.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

class ScheduleScreen extends StatefulWidget {
  final String semester;
  const ScheduleScreen({super.key, required this.semester});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  final _svc = FirestoreService();
  late TabController _tabs;
  int _selectedDayIndex = 0;

  String get _selectedDay => _days[_selectedDayIndex];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _days.length, vsync: this);
    _tabs.addListener(() {
      if (_tabs.index != _selectedDayIndex) {
        setState(() => _selectedDayIndex = _tabs.index);
      }
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Material(
            color: AppTheme.primary,
            child: TabBar(
              controller: _tabs,
              indicatorColor: AppTheme.secondary,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              tabs: _days.map((d) => Tab(text: d)).toList(),
            ),
          ),
          Expanded(
            key: ValueKey(_selectedDay),
            child: StreamBuilder<List<Schedule>>(
              stream: _svc.streamSchedules(semester: widget.semester),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final all = snap.data ?? [];

                final daySchedules = all.where((s) {
                  final dbDay = (s.timeSlot.day ?? '').trim().toLowerCase();
                  final selected = _selectedDay.trim().toLowerCase();
                  return dbDay == selected;
                }).toList()
                  ..sort((a, b) {
                    try {
                      return a.timeSlot.startTime
                          .compareTo(b.timeSlot.startTime);
                    } catch (_) {
                      return 0;
                    }
                  });

                if (daySchedules.isEmpty) {
                  return EmptyState(
                    icon: Icons.calendar_today_rounded,
                    title: 'No classes on $_selectedDay',
                    subtitle: 'Tap + to schedule a class',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: daySchedules.length,
                  itemBuilder: (ctx, i) => _ScheduleCard(
                    schedule: daySchedules[i],
                    svc: _svc,
                    semester: widget.semester,
                    onEdit: () =>
                        _showAddScheduleDialog(existing: daySchedules[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddScheduleDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Schedule Class'),
      ),
    );
  }

  Future<void> _showAddScheduleDialog({Schedule? existing}) async {
    final subjects = await _svc.getSubjects();
    final teachers = await _svc.getTeachers();
    final rooms = await _svc.getRooms();

    if (!mounted) return;

    Subject? selSubject = existing != null
        ? subjects.firstWhere((s) => s.id == existing.subjectId,
        orElse: () => subjects.first)
        : null;

    Teacher? selTeacher = existing != null
        ? teachers.firstWhere((t) => t.id == existing.teacherId,
        orElse: () => teachers.first)
        : null;

    Room? selRoom = existing != null
        ? rooms.firstWhere((r) => r.id == existing.roomId,
        orElse: () => rooms.first)
        : null;

    String selDay = existing?.timeSlot.day ?? _selectedDay;

    final startCtl =
    TextEditingController(text: existing?.timeSlot.startTime ?? '07:30');
    final endCtl =
    TextEditingController(text: existing?.timeSlot.endTime ?? '09:00');

    List<Room> availableRooms = [];
    List<Teacher> availableTeachers = [];
    bool autoMatching = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        Future<void> runAutoMatch() async {
          if (selSubject == null) return;
          setS(() => autoMatching = true);
          final result = await _svc.autoMatch(
            subject: selSubject!,
            timeSlot: TimeSlot(
              day: selDay,
              startTime: startCtl.text,
              endTime: endCtl.text,
            ),
            semester: widget.semester,
          );
          setS(() {
            availableRooms = result.suitableRooms;
            availableTeachers = result.suitableTeachers;
            if (availableRooms.isNotEmpty) selRoom = availableRooms.first;
            if (availableTeachers.isNotEmpty)
              selTeacher = availableTeachers.first;
            autoMatching = false;
          });
        }

        return AlertDialog(
          title: Text(existing == null ? 'Schedule Class' : 'Edit Schedule'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Subject>(
                  value: selSubject,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: subjects
                      .map((s) => DropdownMenuItem(
                    value: s,
                    child: Text('${s.code} – ${s.name}',
                        overflow: TextOverflow.ellipsis),
                  ))
                      .toList(),
                  onChanged: (v) => setS(() => selSubject = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selDay,
                  decoration: const InputDecoration(labelText: 'Day'),
                  items: _days
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) => setS(() => selDay = v!),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: startCtl,
                        decoration: const InputDecoration(
                            labelText: 'Start (HH:mm)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: endCtl,
                        decoration:
                        const InputDecoration(labelText: 'End (HH:mm)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: autoMatching ? null : runAutoMatch,
                    icon: autoMatching
                        ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: Text(autoMatching
                        ? 'Matching…'
                        : 'Auto-Match Teacher + Room'),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Teacher>(
                  value: selTeacher,
                  decoration: const InputDecoration(labelText: 'Teacher'),
                  items: (availableTeachers.isNotEmpty
                      ? availableTeachers
                      : teachers)
                      .map((t) =>
                      DropdownMenuItem(value: t, child: Text(t.name)))
                      .toList(),
                  onChanged: (v) => setS(() => selTeacher = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Room>(
                  value: selRoom,
                  decoration: const InputDecoration(labelText: 'Room'),
                  items: (availableRooms.isNotEmpty ? availableRooms : rooms)
                      .map((r) =>
                      DropdownMenuItem(value: r, child: Text(r.name)))
                      .toList(),
                  onChanged: (v) => setS(() => selRoom = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selSubject == null ||
                    selTeacher == null ||
                    selRoom == null) {
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                      content: Text('Please fill all fields')));
                  return;
                }

                final safeDay = selDay.trim().substring(0, 3);

                final ts = TimeSlot(
                  day: safeDay,
                  startTime: startCtl.text.trim(),
                  endTime: endCtl.text.trim(),
                );

                final sched = Schedule(
                  id: existing?.id ?? '',
                  subjectId: selSubject!.id,
                  subjectCode: selSubject!.code,
                  subjectName: selSubject!.name,
                  teacherId: selTeacher!.id,
                  teacherName: selTeacher!.name,
                  roomId: selRoom!.id,
                  roomName: selRoom!.name,
                  timeSlot: ts,
                  semester: widget.semester,
                  units: selSubject!.units,
                );

                if (existing == null) {
                  await _svc.addSchedule(sched);
                } else {
                  await _svc.updateSchedule(sched);
                }

                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(existing == null ? 'Schedule' : 'Update'),
            ),
          ],
        );
      }),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  final Schedule schedule;
  final FirestoreService svc;
  final String semester;
  final VoidCallback onEdit;

  const _ScheduleCard({
    required this.schedule,
    required this.svc,
    required this.semester,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final s = schedule;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${s.subjectCode} - ${s.subjectName}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  Text('${s.teacherName} • ${s.roomName}'),
                  const SizedBox(height: 6),
                  Text('${s.timeSlot.startTime} - ${s.timeSlot.endTime}'),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'edit') {
                  onEdit();
                } else if (value == 'delete') {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete Schedule'),
                      content: Text(
                          'Remove ${s.subjectCode} on ${s.timeSlot.day}?'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel')),
                        ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Delete')),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await svc.deleteSchedule(s.id, s.teacherId, s.semester);
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}