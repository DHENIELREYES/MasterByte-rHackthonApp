// lib/services/export_service.dart

import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/schedule.dart';
import '../models/teacher.dart';

class ExportService {
  static final ExportService _i = ExportService._();
  factory ExportService() => _i;
  ExportService._();

  // ─── CSV ────────────────────────────────────────────────────────────────────

  String schedulesToCsv(List<Schedule> schedules, {String? title}) {
    final rows = <List<dynamic>>[
      ['Subject Code', 'Subject Name', 'Teacher', 'Room', 'Day', 'Start', 'End', 'Units', 'Semester'],
      ...schedules.map((s) => [
            s.subjectCode,
            s.subjectName,
            s.teacherName,
            s.roomName,
            s.timeSlot.day,
            s.timeSlot.startTime,
            s.timeSlot.endTime,
            s.units,
            s.semester,
          ]),
    ];
    return const ListToCsvConverter().convert(rows);
  }

  String teacherLoadToCsv(List<TeacherLoadRow> rows) {
    final data = <List<dynamic>>[
      ['Teacher', 'Department', 'Total Units', 'Subjects', 'Conflicts'],
      ...rows.map((r) => [
            r.teacherName,
            r.department,
            r.totalUnits,
            r.subjects.join('; '),
            r.conflictCount,
          ]),
    ];
    return const ListToCsvConverter().convert(data);
  }

  // ─── PDF ────────────────────────────────────────────────────────────────────

  Future<Uint8List> schedulesToPdf(
    List<Schedule> schedules, {
    required String title,
    required String semester,
  }) async {
    final pdf = pw.Document();
    final dayOrder = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    final grouped = <String, List<Schedule>>{};
    for (final s in schedules) {
      grouped.putIfAbsent(s.timeSlot.day, () => []).add(s);
    }
    grouped.forEach((_, list) {
      list.sort((a, b) => a.timeSlot.startTime.compareTo(b.timeSlot.startTime));
    });

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title,
                style: pw.TextStyle(
                    fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Text(semester,
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
            pw.Divider(thickness: 1.5),
            pw.SizedBox(height: 8),
          ],
        ),
        build: (ctx) {
          final widgets = <pw.Widget>[];
          for (final day in dayOrder) {
            final daySchedules = grouped[day];
            if (daySchedules == null || daySchedules.isEmpty) continue;

            widgets.add(
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                decoration: const pw.BoxDecoration(color: PdfColors.blueGrey100),
                child: pw.Text(day,
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 13)),
              ),
            );
            widgets.add(pw.SizedBox(height: 4));

            widgets.add(
              pw.TableHelper.fromTextArray(
                headers: ['Time', 'Subject', 'Teacher', 'Room', 'Units'],
                data: daySchedules
                    .map((s) => [
                          '${s.timeSlot.startTime}–${s.timeSlot.endTime}',
                          '${s.subjectCode}\n${s.subjectName}',
                          s.teacherName,
                          s.roomName,
                          '${s.units}',
                        ])
                    .toList(),
                cellStyle: const pw.TextStyle(fontSize: 9),
                headerStyle: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9,
                    color: PdfColors.white),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.blueGrey800),
                oddRowDecoration:
                    const pw.BoxDecoration(color: PdfColors.blueGrey50),
                cellAlignments: {
                  0: pw.Alignment.center,
                  4: pw.Alignment.center,
                },
              ),
            );
            widgets.add(pw.SizedBox(height: 16));
          }
          return widgets;
        },
      ),
    );

    return pdf.save();
  }

  Future<Uint8List> teacherLoadReportPdf(
    List<TeacherLoadRow> rows, {
    required String semester,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Teacher Load Report',
                style: pw.TextStyle(
                    fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Text(semester,
                style: const pw.TextStyle(
                    fontSize: 11, color: PdfColors.grey700)),
            pw.Divider(thickness: 1.5),
            pw.SizedBox(height: 8),
          ],
        ),
        build: (ctx) => [
          pw.TableHelper.fromTextArray(
            headers: ['Teacher', 'Dept', 'Units', 'Subjects', 'Conflicts'],
            data: rows
                .map((r) => [
                      r.teacherName,
                      r.department,
                      '${r.totalUnits}',
                      r.subjects.join(', '),
                      '${r.conflictCount}',
                    ])
                .toList(),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9,
                color: PdfColors.white),
            headerDecoration:
                const pw.BoxDecoration(color: PdfColors.indigo800),
            oddRowDecoration:
                const pw.BoxDecoration(color: PdfColors.indigo50),
            cellAlignments: {
              2: pw.Alignment.center,
              4: pw.Alignment.center,
            },
          ),
        ],
      ),
    );

    return pdf.save();
  }
}

class TeacherLoadRow {
  final String teacherName;
  final String department;
  final int totalUnits;
  final List<String> subjects;
  final int conflictCount;

  TeacherLoadRow({
    required this.teacherName,
    required this.department,
    required this.totalUnits,
    required this.subjects,
    required this.conflictCount,
  });

  factory TeacherLoadRow.from(
      Teacher teacher, List<Schedule> schedules, int conflicts) {
    return TeacherLoadRow(
      teacherName: teacher.name,
      department: teacher.department,
      totalUnits: teacher.totalUnits,
      subjects: schedules.map((s) => s.subjectCode).toSet().toList(),
      conflictCount: conflicts,
    );
  }
}
