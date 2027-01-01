part of 'result_pdf.dart';

/// The pages being written, and where the next line goes on the last one.
class _ResultLayout {
  _ResultLayout(this.right);

  /// Where heading text must stop.
  int right;
  final pages = <StringBuffer>[StringBuffer()];
  var y = _top;

  /// When set, headings are numbered from here (so a part taken out leaves
  /// no gap); null keeps the number written in the heading.
  int? sectionNo;

  void newPage() {
    pages.add(StringBuffer());
    y = _top;
  }

  /// Starts a new page unless [height] points are left on this one.
  void need(int height) {
    if (y - height < _bottom) newPage();
  }

  void put(String value, int x, int size, bool bold) {
    pages.last.writeln(
      'BT /${bold ? 'F2' : 'F1'} $size Tf $x $y Td '
      '(${_pdfText(value)}) Tj ET',
    );
  }

  void rule() {
    pages.last.writeln('0.5 w $_left ${y + 4} m 545 ${y + 4} l S');
  }

  void text(String value, {int size = 10, bool bold = false, int x = _left}) {
    // Helvetica averages a little over half its size per character.
    for (final line in wrapText(value, (right - x) * 20 ~/ (11 * size))) {
      need(size + 5);
      put(line, x, size, bold);
      y -= size + 5;
    }
  }

  void row(List<String> cells, {bool bold = false}) {
    final wrapped = [
      for (var i = 0; i < _columns.length; i++)
        wrapText(cells[i], _columns[i].$2),
    ];
    final height = wrapped.fold<int>(
      1,
      (most, c) => c.length > most ? c.length : most,
    );
    need(height * 13);
    final start = y;
    for (var i = 0; i < _columns.length; i++) {
      y = start;
      for (final line in wrapped[i]) {
        put(line, _columns[i].$1, 10, bold);
        y -= 13;
      }
    }
    y = start - height * 13;
  }
}
