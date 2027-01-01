part of 'result_pdf.dart';

/// "Label: ......" with dots to the right margin, or the value when given.
void _filledLine(_ResultLayout page, String label, String? value) {
  page.need(20);
  final text = '$label ';
  page.pages.last.writeln(
    'BT /F1 11 Tf $_left ${page.y} Td (${_pdfText(text)}) Tj ET',
  );
  final x = _left + _tw(text, 11);
  if (value != null && value.isNotEmpty) {
    page.pages.last.writeln(
      'BT /F1 11 Tf ${x.round()} ${page.y} Td (${_pdfText(value)}) Tj ET',
    );
  } else {
    final dots = ((545 - x - 2) / _tw('.', 11)).floor();
    page.pages.last.writeln(
      'BT /F1 11 Tf ${x.round()} ${page.y} Td '
      '(${'.' * (dots < 0 ? 0 : dots)}) Tj ET',
    );
  }
  page.y -= 17;
}

/// A ruled table starting at [x0]; a row never splits across pages.
void _table(
  _ResultLayout page,
  int x0,
  List<int> widths,
  List<List<_Cell>> rows, {
  int size = 10,
}) {
  const pad = 4;
  final lineHeight = size + 3;
  for (final row in rows) {
    final wrapped = [
      for (var i = 0; i < widths.length; i++)
        _wrapSpans(
          [(row[i].text, row[i].bold)],
          size,
          (widths[i] - 2 * pad).toDouble(),
        ),
    ];
    final most = wrapped.fold<int>(1, (m, l) => l.length > m ? l.length : m);
    final height = most * lineHeight + 2 * pad - 2;
    page.need(height + 4);
    final top = page.y;
    var x = x0;
    for (var i = 0; i < widths.length; i++) {
      page.pages.last.writeln(
        '0.8 w $x ${top - height} ${widths[i]} $height re S',
      );
      for (var k = 0; k < wrapped[i].length; k++) {
        final line = wrapped[i][k];
        final tx = row[i].left
            ? x + pad.toDouble()
            : x + (widths[i] - _lineWidth(line, size)) / 2;
        _drawLine(
          page,
          line,
          size,
          tx,
          (top - pad - size * 0.8 - k * lineHeight).round(),
        );
      }
      x += widths[i];
    }
    page.y = top - height;
  }
  page.y -= 12;
}
