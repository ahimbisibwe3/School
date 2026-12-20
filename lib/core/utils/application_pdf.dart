part of 'result_pdf.dart';

/// A one-column A4 page or more: the school's name, [title], then each row as
/// "label: value". [photo] is a JPEG, printed top right. A row with an empty
/// value is a sub-heading.
Uint8List buildAdmissionPdf({
  required String title,
  required List<(String, String)> rows,
  Uint8List? photo,
}) {
  final size = photo == null ? null : jpegSize(photo);
  final pages = <String>[];
  var page = StringBuffer();
  var y = _top;

  void text(String value, {int x = _left, int fontSize = 11, bool bold = false}) {
    page.write('BT /${bold ? 'F2' : 'F1'} $fontSize Tf $x $y Td '
        '(${_pdfText(value)}) Tj ET\n');
  }

  if (size != null) {
    page.write('q $_photoSide 0 0 $_photoSide ${545 - _photoSide} '
        '${_top - _photoSide} cm /Photo Do Q\n');
  }
  text('configsch', fontSize: 15, bold: true);
  y -= 22;
  text(title, fontSize: 12, bold: true);
  y = _top - _photoSide - 20;

  for (final (label, value) in rows) {
    final lines = value.isEmpty ? [''] : wrapText(value, 55);
    if (y - lines.length * 16 < _bottom) {
      pages.add(page.toString());
      page = StringBuffer();
      y = _top;
    }
    if (value.isEmpty) {
      y -= 8;
      text(label, bold: true);
      y -= 18;
      continue;
    }
    text(label, bold: true);
    for (final line in lines) {
      text(line, x: 220);
      y -= 16;
    }
  }
  pages.add(page.toString());
  return _assemble(pages, {
    if (size != null) 'Photo': (photo!, size),
  });
}
