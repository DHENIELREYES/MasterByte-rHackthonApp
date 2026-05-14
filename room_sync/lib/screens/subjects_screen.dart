// lib/screens/subjects_screen.dart

import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/subject.dart';
import '../theme.dart';
import '../widgets/stat_card.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  final _svc = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<Subject>>(
        stream: _svc.streamSubjects(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final subjects = snap.data ?? [];
          if (subjects.isEmpty) {
            return EmptyState(
              icon: Icons.book_rounded,
              title: 'No subjects yet',
              action: ElevatedButton.icon(
                onPressed: () => _showSubjectDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Add Subject'),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: subjects.length,
            itemBuilder: (ctx, i) => _SubjectCard(
              subject: subjects[i],
              onEdit: () => _showSubjectDialog(subject: subjects[i]),
              onDelete: () => _svc.deleteSubject(subjects[i].id),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSubjectDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Subject'),
      ),
    );
  }

  Future<void> _showSubjectDialog({Subject? subject}) async {
    final codeCtl = TextEditingController(text: subject?.code);
    final nameCtl = TextEditingController(text: subject?.name);
    final unitsCtl =
        TextEditingController(text: subject?.units.toString() ?? '3');
    final enrollCtl = TextEditingController(
        text: subject?.enrolledStudents.toString() ?? '0');
    final deptCtl = TextEditingController(text: subject?.department);
    var type = subject?.type ?? SubjectType.lecture;
    var needsProjector = subject?.needsProjector ?? false;
    var needsLab = subject?.needsLab ?? false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return AlertDialog(
          title: Text(subject == null ? 'Add Subject' : 'Edit Subject'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: codeCtl,
                        decoration:
                            const InputDecoration(labelText: 'Subject Code'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: unitsCtl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Units'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtl,
                  decoration:
                      const InputDecoration(labelText: 'Subject Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: deptCtl,
                  decoration:
                      const InputDecoration(labelText: 'Department'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: enrollCtl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Enrolled Students'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<SubjectType>(
                  value: type,
                  decoration:
                      const InputDecoration(labelText: 'Subject Type'),
                  items: SubjectType.values
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.name),
                          ))
                      .toList(),
                  onChanged: (v) => setS(() => type = v!),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  title: const Text('Requires Projector'),
                  value: needsProjector,
                  onChanged: (v) => setS(() => needsProjector = v!),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                CheckboxListTile(
                  title: const Text('Requires Laboratory'),
                  value: needsLab,
                  onChanged: (v) => setS(() => needsLab = v!),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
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
                final s = Subject(
                  id: subject?.id ?? '',
                  code: codeCtl.text.trim(),
                  name: nameCtl.text.trim(),
                  units: int.tryParse(unitsCtl.text) ?? 3,
                  type: type,
                  enrolledStudents:
                      int.tryParse(enrollCtl.text) ?? 0,
                  department: deptCtl.text.trim(),
                  needsProjector: needsProjector,
                  needsLab: needsLab,
                );
                if (subject == null) {
                  await _svc.addSubject(s);
                } else {
                  await _svc.updateSubject(s);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(subject == null ? 'Add' : 'Save'),
            ),
          ],
        );
      }),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  final Subject subject;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SubjectCard({
    required this.subject,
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
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(subject.code,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(subject.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                      Text(subject.department,
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${subject.units}',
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
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _chip(subject.type.name, AppTheme.secondary),
                _chip(
                    '${subject.enrolledStudents} students',
                    AppTheme.primary),
                if (subject.needsProjector)
                  _chip('Needs Projector', AppTheme.warning),
                if (subject.needsLab)
                  _chip('Needs Lab', AppTheme.error),
              ],
            ),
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

  Widget _chip(String label, Color color) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
          border:
              Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w600)),
      );
}
