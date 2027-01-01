part of 'result_pdf.dart';

/// The signature: a line to sign on, the Registrar's name and position.
void _circularSignature(_ResultLayout page, PrintedSignature? by) {
  // Drawn line by line: it may sit a little lower than body text, above the
  // footer rule, rather than go to a page of its own.
  page.need(44);
  page.y -= 16;
  page.pages.last.writeln(
    'BT /F1 11 Tf $_left ${page.y} Td (${'.' * 40}) Tj ET',
  );
  final name = by?.name.trim() ?? '';
  final position = by?.position.trim() ?? '';
  for (final (line, bold) in [
    if (name.isNotEmpty) (name.toUpperCase(), true),
    (position.isNotEmpty ? position : 'Registrar', false),
  ]) {
    page.y -= 14;
    _drawLine(page, [(line, bold)], 11, _left.toDouble(), page.y);
  }
}

/// The school's motto under a rule at the foot of every page.
void _circularFooters(_ResultLayout page, String motto) {
  if (motto.trim().isEmpty) return;
  for (final p in page.pages) {
    p.writeln('0.8 w $_left 46 m 545 46 l S');
    final x = _left + (495 - _tw(motto.trim(), 10)) / 2;
    p.writeln(
      'BT /F1 10 Tf ${x.round()} 32 Td (${_pdfText(motto.trim())}) Tj ET',
    );
  }
}
