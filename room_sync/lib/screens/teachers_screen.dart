// lib/screens/teachers_screen.dart

import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/teacher.dart';
import '../models/time_slot.dart'; // FIX: TimeSlot lives here, not in teacher.dart
import '../theme.dart';
import '../widgets/stat_card.dart';

class TeachersScreen extends StatefulWidget {
  const TeachersScreen({super.key});

  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  final _svc = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<Teacher>>(
        stream: _svc.streamTeachers(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final teachers = snap.data ?? [];
          if (teachers.isEmpty) {
            return EmptyState(
              icon: Icons.people_rounded,
              title: 'No teachers yet',
              action: ElevatedButton.icon(
                onPressed: () => _showTeacherDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Add Teacher'),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: teachers.length,
            itemBuilder: (ctx, i) => _TeacherCard(
              teacher: teachers[i],
              onEdit: () => _showTeacherDialog(teacher: teachers[i]),
              onDelete: () => _svc.deleteTeacher(teachers[i].id),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTeacherDialog(),
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Teacher'),
      ),
    );
  }

  Future<void> _showTeacherDialog({Teacher? teacher}) async {
    final nameCtl = TextEditingController(text: teacher?.name);
    final emailCtl = TextEditingController(text: teacher?.email);
    final deptCtl = TextEditingController(text: teacher?.department);
    final expertiseCtl = TextEditingController(
        text: teacher?.expertise.join(', '));
    final availCtl = TextEditingController(
        text: teacher?.availability
            .map((a) => '${a.day} ${a.startTime}-${a.endTime}')
            .join(', '));

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(teacher == null ? 'Add Teacher' : 'Edit Teacher'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtl,
                  decoration: const InputDecoration(labelText: 'Full Name')),
              const SizedBox(height: 12),
              TextField(
                  controller: emailCtl,
                  decoration: const InputDecoration(labelText: 'Email')),
              const SizedBox(height: 12),
              TextField(
                  controller: deptCtl,
                  decoration:
                  const InputDecoration(labelText: 'Department')),
              const SizedBox(height: 12),
              TextField(
                controller: expertiseCtl,
                decoration: const InputDecoration(
                    labelText: 'Expertise (subject codes, comma separated)',
                    hintText: 'CS101, MATH201, IT301'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: availCtl,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Availability',
                    hintText: 'Mon 07:30-09:00, Tue 10:00-12:00'),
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
              final availability = _parseAvailability(availCtl.text);
              final t = Teacher(
                id: teacher?.id ?? '',
                name: nameCtl.text.trim(),
                email: emailCtl.text.trim(),
                department: deptCtl.text.trim(),
                expertise: expertiseCtl.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList(),
                availability: availability,
                totalUnits: teacher?.totalUnits ?? 0,
              );
              if (teacher == null) {
                await _svc.addTeacher(t);
              } else {
                await _svc.updateTeacher(t);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(teacher == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }

  List<TimeSlot> _parseAvailability(String text) {
    final slots = <TimeSlot>[];
    for (final part in text.split(',')) {
      final trimmed = part.trim();
      final match =
      RegExp(r'(\w+)\s+(\d{2}:\d{2})-(\d{2}:\d{2})').firstMatch(trimmed);
      if (match != null) {
        slots.add(TimeSlot(
          day: match.group(1)!,
          startTime: match.group(2)!,
          endTime: match.group(3)!,
        ));
      }
    }
    return slots;
  }
}

class _TeacherCard extends StatelessWidget {
  final Teacher teacher;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TeacherCard({
    required this.teacher,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppTheme.primary.withOpacity(0.15),
                  child: Text(
                    teacher.name.substring(0, 1).toUpperCase(),
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(teacher.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15)),
                      Text(teacher.department,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${teacher.totalUnits}',
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primary)),
                    const Text('units',
                        style:
                        TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              ],
            ),
            if (teacher.expertise.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: teacher.expertise
                    .map((e) => Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.secondary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                        color: AppTheme.secondary.withOpacity(0.3)),
                  ),
                  child: Text(e,
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.secondary,
                          fontWeight: FontWeight.w600)),
                ))
                    .toList(),
              ),
            ],
            if (teacher.availability.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Available: ${teacher.availability.map((a) => a.display).join(', ')}',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
            ],
            const Divider(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_rounded,
                      size: 16, color: AppTheme.error),
                  label: const Text('Delete',
                      style: TextStyle(color: AppTheme.error)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}