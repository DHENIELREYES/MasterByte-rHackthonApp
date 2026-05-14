import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../services/firestore_service.dart';
import '../services/export_service.dart';
import '../services/teacher_load_optimizer.dart';
import '../models/teacher.dart';
import '../models/schedule.dart';
import '../theme.dart';

class TeacherLoadScreen extends StatefulWidget {
  final String semester;
  const TeacherLoadScreen({super.key, required this.semester});

  @override
  State<TeacherLoadScreen> createState() => _TeacherLoadScreenState();
}

class _TeacherLoadScreenState extends State<TeacherLoadScreen> {
  final _svc = FirestoreService();
  final _export = ExportService();

  Future<List<Map<String, dynamic>>>? _analysisFuture;

  @override
  void initState() {
    super.initState();
    _refreshAnalysis();
  }

  void _refreshAnalysis() {
    setState(() {
      _analysisFuture = TeacherLoadOptimizer.analyzeTeacherLoad(widget.semester);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Load Analysis: ${widget.semester}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshAnalysis,
          ),
        ],
      ),
      body: StreamBuilder<List<Teacher>>(
        stream: _svc.streamTeachers(),
        builder: (context, teacherSnap) {
          if (teacherSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (teacherSnap.hasError) {
            return Center(child: Text('Error: ${teacherSnap.error}'));
          }

          final teachers = teacherSnap.data ?? [];
          if (teachers.isEmpty) {
            return const Center(child: Text('No teachers added yet'));
          }

          return FutureBuilder<List<Map<String, dynamic>>>(
            future: _analysisFuture,
            builder: (context, aiSnap) {
              if (aiSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final aiInsights = aiSnap.data ?? [];

              // FIX: totalUnits is a plain int on the Teacher model — no ?? needed,
              // but kept defensively via a cast to avoid issues if the model changes.
              final totalUnits = teachers.fold<int>(
                  0, (sum, t) => sum + (t.totalUnits as int? ?? 0));
              final overloaded =
                  aiInsights.where((e) => e['status'] == 'Overloaded').length;
              final underloaded =
                  aiInsights.where((e) => e['status'] == 'Underloaded').length;

              return Column(
                children: [
                  _buildSummaryHeader(
                      teachers.length, totalUnits, overloaded, underloaded),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async => _refreshAnalysis(),
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: aiInsights.length,
                        itemBuilder: (ctx, i) =>
                            _LoadListTile(row: aiInsights[i]),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _exportPdf,
        icon: const Icon(Icons.picture_as_pdf_rounded),
        label: const Text('Export PDF'),
      ),
    );
  }

  Widget _buildSummaryHeader(
      int count, int units, int over, int under) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
              child: _SummaryCard(
                  label: 'Teachers',
                  value: '$count',
                  icon: Icons.people)),
          Expanded(
              child: _SummaryCard(
                  label: 'Total Units',
                  value: '$units',
                  icon: Icons.bar_chart)),
          Expanded(
            child: _SummaryCard(
                label: 'Overloaded',
                value: '$over',
                icon: Icons.warning,
                color: AppTheme.error),
          ),
          Expanded(
            child: _SummaryCard(
                label: 'Underloaded',
                value: '$under',
                icon: Icons.trending_up,
                color: AppTheme.warning),
          ),
        ],
      ),
    );
  }

  Future<void> _exportPdf() async {
    final teachers = await _svc.getTeachers();
    final schedules =
    await _svc.streamSchedules(semester: widget.semester).first;

    final rows = teachers.map((t) {
      final ts = schedules.where((s) => s.teacherId == t.id).toList();
      return TeacherLoadRow.from(t, ts, 0);
    }).toList();

    final pdf = await _export.teacherLoadReportPdf(rows,
        semester: widget.semester);
    await Printing.layoutPdf(onLayout: (_) async => pdf);
  }
}

class _LoadListTile extends StatelessWidget {
  final Map<String, dynamic> row;
  const _LoadListTile({required this.row});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;

    switch (row['status']) {
      case 'Overloaded':
        color = AppTheme.error;
        icon = Icons.warning_rounded;
        break;
      case 'Underloaded':
        color = AppTheme.warning;
        icon = Icons.trending_up_rounded;
        break;
      default:
        color = AppTheme.success;
        icon = Icons.check_circle_rounded;
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.15),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    // FIX: Was row['teacher'] — optimizer now outputs 'teacherName'
                    row['teacherName'] ?? 'Unknown',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Load: ${row['hours']} units',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'AI Suggestion: ${row['suggestion']}',
                    style: TextStyle(
                        fontSize: 12,
                        color: color,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.primary;

    return Card(
      margin: const EdgeInsets.all(4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: c, size: 22),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w900, color: c),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style:
              TextStyle(fontSize: 10, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}