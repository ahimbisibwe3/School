part of 'result_pdf.dart';

void _drawSections(_ResultLayout page, ResultDocument document) {
  for (final section in document.sections) {
    // Keeps a heading with its first lines.
    page.need(80);
    page.y -= 12;
    page.text(section.heading, size: 12, bold: true);
    page.y -= 2;
    page.row(_headings, bold: true);
    page.rule();
    page.y -= 3;
    for (final r in section.rows) {
      // A long table repeats its headings on the next page.
      if (page.y - 39 < _bottom) {
        page.newPage();
        page.row(_headings, bold: true);
        page.rule();
        page.y -= 3;
      }
      page.row([r.unit, r.coursework, r.uhpab, r.grade, r.points]);
    }
    if (section.summary.trim().isNotEmpty) {
      page.text(section.summary, bold: true);
    }
  }
}

void _drawSigning(
  _ResultLayout page,
  ResultDocument document,
  List<PrintedSignature>? signatures,
  List<String> marks,
) {
  final wording = document.wording;
  page.need(130);
  page.y -= 30;
  if (signatures == null) {
    for (final key in ['signatory1', 'signatory2']) {
      final who = wording[key]?.trim() ?? '';
      if (who.isEmpty) continue;
      page.text('$who: ______________________   Date: ____________', size: 11);
      page.y -= 22;
    }
  } else {
    for (final s in signatures) {
      final date = s.date;
      page.text('Signed by: ${s.name}', size: 11, bold: true);
      page.text('Position: ${s.position}', size: 11);
      if (date != null) {
        page.text(
          'Date signed: ${date.day} ${_months[date.month - 1]} ${date.year}',
          size: 11,
        );
      }
      page.y -= 14;
    }
    // Who prepared it and, once verified, the boss's mark.
    for (final mark in marks) {
      page.text(mark, size: 10);
    }
    if (marks.isNotEmpty) page.y -= 10;
  }
  page.text(wording['footer'] ?? '', size: 9);
}
