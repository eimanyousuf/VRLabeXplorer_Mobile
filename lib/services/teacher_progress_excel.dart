import 'dart:typed_data';

import '../models/teacher_progress_data.dart';
import 'xlsx_writer.dart';

/// The Teacher "Export Report" workbook — a port of the website's
/// `handleExportReport` (TeacherTrackProgress.tsx): the same sheets
/// (Student Progress, Summary, Quiz Analytics), columns, title band,
/// green header row, striped rows, colour-coded scores and frozen header.
class TeacherProgressExcel {
  const TeacherProgressExcel._();

  // ---------- website colours (ARGB) ----------
  static const String _brandDark = 'FF166534';
  static const String _brandMain = 'FF059669';
  static const String _headerText = 'FFFFFFFF';
  static const String _rowAlt = 'FFECFDF5';
  static const String _green = 'FF15803D';
  static const String _greenFill = 'FFDCFCE7';
  static const String _amber = 'FFB45309';
  static const String _amberFill = 'FFFEF3C7';
  static const String _red = 'FFB91C1C';
  static const String _redFill = 'FFFEE2E2';
  static const String _border = 'FFA7F3D0';

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// `Teacher_Progress_Report_2026-11-15.xlsx` (website file name).
  static String fileName([DateTime? now]) {
    final d = now ?? DateTime.now();
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');

    return 'Teacher_Progress_Report_${d.year}-$month-$day.xlsx';
  }

  static const String mimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  /// Website: `scoreStyle(value, goodAt = 85, okAt = 70)`.
  static ({String font, String fill}) _score(int value) {
    if (value >= 85) return (font: _green, fill: _greenFill);
    if (value >= 70) return (font: _amber, fill: _amberFill);
    return (font: _red, fill: _redFill);
  }

  // ---------- shared styles ----------

  static const XlsxStyle _titleStyle = XlsxStyle(
    bold: true,
    fontSize: 16,
    fontColor: _headerText,
    fillColor: _brandDark,
    horizontal: 'left',
    vertical: 'center',
    indent: 1,
  );

  static const XlsxStyle _subtitleStyle = XlsxStyle(
    italic: true,
    fontSize: 10,
    fontColor: 'FF365A4A',
    horizontal: 'left',
    vertical: 'center',
    indent: 1,
  );

  static const XlsxStyle _headerStyle = XlsxStyle(
    bold: true,
    fontColor: _headerText,
    fillColor: _brandMain,
    border: true,
    horizontal: 'center',
    vertical: 'center',
    wrapText: true,
  );

  static XlsxStyle _body({required bool alt, required bool left}) {
    return XlsxStyle(
      border: true,
      horizontal: left ? 'left' : 'center',
      vertical: 'center',
      fillColor: alt ? _rowAlt : null,
    );
  }

  static XlsxStyle _scoreCell(int value) {
    final colors = _score(value);

    return XlsxStyle(
      bold: true,
      fontColor: colors.font,
      fillColor: colors.fill,
      border: true,
      horizontal: 'center',
      vertical: 'center',
      numberFormat: '0"%"',
    );
  }

  /// Rows 1 – 3 of every sheet: title band, "Generated on", spacer.
  static List<XlsxRow> _titleRows(
      String title,
      String generatedOn,
      int columns,
      ) {
    // Merged cells keep the styling of every cell in the range.
    return [
      XlsxRow(
        [
          XlsxCell(title, style: _titleStyle),
          for (var i = 1; i < columns; i++)
            const XlsxCell(null, style: _titleStyle),
        ],
        height: 28,
      ),
      XlsxRow(
        [
          XlsxCell('Generated on $generatedOn', style: _subtitleStyle),
          for (var i = 1; i < columns; i++)
            const XlsxCell(null, style: _subtitleStyle),
        ],
        height: 18,
      ),
      const XlsxRow([], height: 6),
    ];
  }

  static XlsxRow _headerRow(List<String> headers) {
    return XlsxRow(
      [for (final h in headers) XlsxCell(h, style: _headerStyle)],
      height: 28,
    );
  }

  static String _lastColumn(int columns) =>
      String.fromCharCode(64 + columns); // fine for the 2 – 10 used here

  /// Builds the finished `.xlsx` for [data].
  static Uint8List build(TeacherProgressData data, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final generatedOn =
        '${today.day} ${_months[today.month - 1]} ${today.year}';

    // ---------------- Student Progress ----------------
    const studentHeaders = [
      'Student Name',
      'Email',
      'Roll Number',
      'Class',
      'Total Assigned',
      'Completed',
      'In Progress',
      'Pending',
      'Average Marks (%)',
      'Completion Rate (%)',
    ];

    final studentRows = <XlsxRow>[
      ..._titleRows(
        'Teacher — Student Progress Report',
        generatedOn,
        studentHeaders.length,
      ),
      _headerRow(studentHeaders),
    ];

    for (var i = 0; i < data.students.length; i++) {
      final s = data.students[i];
      final alt = i % 2 == 1;

      XlsxStyle text(int col) => _body(alt: alt, left: col <= 4);

      studentRows.add(
        XlsxRow([
          XlsxCell(s.studentName, style: text(1)),
          XlsxCell(s.studentEmail, style: text(2)),
          XlsxCell(s.rollNumber, style: text(3)),
          XlsxCell(s.studentClass, style: text(4)),
          XlsxCell(s.totalAssigned, style: text(5)),
          XlsxCell(s.completed, style: text(6)),
          XlsxCell(s.inProgress, style: text(7)),
          XlsxCell(s.pending, style: text(8)),
          XlsxCell(s.averageMarks, style: _scoreCell(s.averageMarks)),
          XlsxCell(s.completionRate, style: _scoreCell(s.completionRate)),
        ]),
      );
    }

    final studentSheet = XlsxSheet(
      name: 'Student Progress',
      columnWidths: const [22, 28, 14, 12, 14, 12, 12, 10, 16, 18],
      rows: studentRows,
      merges: [
        'A1:${_lastColumn(studentHeaders.length)}1',
        'A2:${_lastColumn(studentHeaders.length)}2',
      ],
      frozenRows: 4,
    );

    // ---------------- Summary ----------------
    final summary = <(String, Object)>[
      ('Total Students', data.students.length),
      ('Average Completion Rate', '${data.avgCompletionRate}%'),
      ('Average Marks', '${data.avgMarks}%'),
      ('Total Practicals Assigned', data.totalAssigned),
      ('Completed Practicals', data.completed),
      ('In Progress Practicals', data.inProgress),
      ('Pending Practicals', data.pending),
      ('Total Quizzes', data.quizStats.length),
      ('Total Quiz Attempts', data.totalQuizAttempts),
      ('Overall Average Quiz Score', '${data.overallAvgQuizScore}%'),
    ];

    final summaryRows = <XlsxRow>[
      ..._titleRows('Teacher Progress Summary', generatedOn, 2),
      _headerRow(const ['Metric', 'Value']),
    ];

    for (var i = 0; i < summary.length; i++) {
      final alt = i % 2 == 1;
      final plain = _body(alt: alt, left: true);

      summaryRows.add(
        XlsxRow([
          XlsxCell(
            summary[i].$1,
            style: XlsxStyle(
              bold: true,
              fontColor: _brandDark,
              border: true,
              horizontal: 'left',
              vertical: 'center',
              fillColor: alt ? _rowAlt : null,
            ),
          ),
          XlsxCell(summary[i].$2, style: plain),
        ]),
      );
    }

    final summarySheet = XlsxSheet(
      name: 'Summary',
      columnWidths: const [34, 22],
      rows: summaryRows,
      merges: const ['A1:B1', 'A2:B2'],
    );

    final sheets = <XlsxSheet>[studentSheet, summarySheet];

    // ---------------- Quiz Analytics (only when there are quizzes) --------
    if (data.quizStats.isNotEmpty) {
      const quizHeaders = [
        'Quiz Title',
        'Subject',
        'Assigned',
        'Attempted',
        'Pending',
        'Avg Score (%)',
        'High Scorers (≥85%)',
        'Mid Scorers (70–84%)',
        'Low Scorers (<70%)',
      ];

      final quizRows = <XlsxRow>[
        ..._titleRows(
          'Teacher — Quiz Analytics Report',
          generatedOn,
          quizHeaders.length,
        ),
        _headerRow(quizHeaders),
      ];

      for (var i = 0; i < data.quizStats.length; i++) {
        final q = data.quizStats[i];
        final alt = i % 2 == 1;

        XlsxStyle text(int col) => _body(alt: alt, left: col <= 2);

        quizRows.add(
          XlsxRow([
            XlsxCell(q.title, style: text(1)),
            XlsxCell(q.subject, style: text(2)),
            XlsxCell(q.assignedCount, style: text(3)),
            XlsxCell(q.attempted, style: text(4)),
            XlsxCell(q.pending, style: text(5)),
            XlsxCell(q.avgScore, style: _scoreCell(q.avgScore)),
            XlsxCell(q.highScorers, style: text(7)),
            XlsxCell(q.midScorers, style: text(8)),
            XlsxCell(q.lowScorers, style: text(9)),
          ]),
        );
      }

      sheets.add(
        XlsxSheet(
          name: 'Quiz Analytics',
          columnWidths: const [26, 14, 10, 10, 10, 14, 18, 18, 16],
          rows: quizRows,
          merges: [
            'A1:${_lastColumn(quizHeaders.length)}1',
            'A2:${_lastColumn(quizHeaders.length)}2',
          ],
          frozenRows: 4,
        ),
      );
    }

    return XlsxWorkbook(
      sheets: sheets,
      borderColor: _border,
    ).build();
  }
}
