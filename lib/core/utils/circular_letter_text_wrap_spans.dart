part of 'result_pdf.dart';

/// [spans] broken into lines no wider than [room] points.
List<List<_Span>> _wrapSpans(List<_Span> spans, int size, double room) {
  final words = <_Span>[];
  for (final (text, bold) in spans) {
    for (final w in text.split(RegExp(r'\s+'))) {
      if (w.isNotEmpty) words.add((w, bold));
    }
  }
  final lines = <List<_Span>>[];
  var line = <_Span>[];
  var used = 0.0;
  final space = _tw(' ', size);
  for (final word in words) {
    final w = _tw(word.$1, size, bold: word.$2);
    if (line.isNotEmpty && used + space + w > room) {
      lines.add(line);
      line = [];
      used = 0;
    }
    used += (line.isEmpty ? 0 : space) + w;
    line.add(word);
  }
  if (line.isNotEmpty) lines.add(line);
  return lines;
}

/// One line of words at [x], baseline [y]; bold and plain runs side by side.
void _drawLine(
  _ResultLayout page,
  List<_Span> line,
  int size,
  double x,
  int y,
) {
  var cx = x;
  var i = 0;
  while (i < line.length) {
    final bold = line[i].$2;
    final run = StringBuffer();
    var j = i;
    while (j < line.length && line[j].$2 == bold) {
      if (j > i) run.write(' ');
      run.write(line[j].$1);
      j++;
    }
    if (j < line.length) run.write(' ');
    final text = run.toString();
    page.pages.last.writeln(
      'BT /${bold ? 'F2' : 'F1'} $size Tf ${cx.round()} $y Td '
      '(${_pdfText(text)}) Tj ET',
    );
    cx += _tw(text, size, bold: bold);
    i = j;
  }
}

/// A paragraph from [left] to [right], plain or centred, then [after] points
/// of space.
void _para(
  _ResultLayout page,
  List<_Span> spans, {
  int size = 11,
  int left = _left,
  int right = 545,
  bool center = false,
  int after = 6,
}) {
  for (final line in _wrapSpans(spans, size, (right - left).toDouble())) {
    page.need(size + 6);
    final x = center
        ? left + ((right - left) - _lineWidth(line, size)) / 2
        : left.toDouble();
    _drawLine(page, line, size, x, page.y);
    page.y -= size + 4;
  }
  page.y -= after;
}
