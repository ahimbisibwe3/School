import 'dart:convert';
import 'dart:typed_data';

/// One line of a slip. [pageBreak] starts a new page instead of writing text.
class SlipLine {
  final String text;
  final int size;
  final bool bold;
  final int gap;
  final bool pageBreak;

  const SlipLine(this.text, {this.size = 11, this.bold = false, this.gap = 18})
      : pageBreak = false;
  const SlipLine.newPage()
      : text = '',
        size = 0,
        bold = false,
        gap = 0,
        pageBreak = true;
  const SlipLine.space([int gap = 12])
      : text = '',
        size = 10,
        bold = false,
        gap = gap,
        pageBreak = false;
}

String _escape(String value) => String.fromCharCodes([
      for (final c in value.runes)
        (c >= 32 && c < 127) || (c >= 160 && c <= 255) ? c : 63,
    ]).replaceAllMapped(RegExp(r'[\\()]'), (m) => '\\${m[0]}');

/// A plain A4 PDF of [lines]: long lines wrap, full pages continue on the
/// next one.
Uint8List slipPdf(List<SlipLine> lines) {
  final pages = <StringBuffer>[StringBuffer()];
  var y = 790;
  for (final line in lines) {
    if (line.pageBreak) {
      if (pages.last.isNotEmpty) pages.add(StringBuffer());
      y = 790;
      continue;
    }
    var rest = line.text;
    do {
      var cut = rest.length;
      if (cut > 78) {
        final space = rest.lastIndexOf(' ', 78);
        cut = space > 0 ? space : 78;
      }
      if (y < 60) {
        pages.add(StringBuffer());
        y = 790;
      }
      if (rest.isNotEmpty) {
        pages.last.writeln('BT /${line.bold ? 'F2' : 'F1'} ${line.size} Tf '
            '56 $y Td (${_escape(rest.substring(0, cut))}) Tj ET');
      }
      rest = rest.substring(cut).trimLeft();
      y -= line.gap;
    } while (rest.isNotEmpty);
  }

  const font = '<< /Type /Font /Subtype /Type1 /Encoding /WinAnsiEncoding '
      '/BaseFont /Helvetica';
  final objects = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [${[
      for (var i = 0; i < pages.length; i++) '${5 + 2 * i} 0 R'
    ].join(' ')}] /Count ${pages.length} >>',
    '$font >>',
    '$font-Bold >>',
    for (var i = 0; i < pages.length; i++) ...[
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
          '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> '
          '/Contents ${6 + 2 * i} 0 R >>',
      '<< /Length ${pages[i].length} >>\nstream\n${pages[i]}endstream',
    ],
  ];
  // Every character is one byte, so string lengths are byte offsets.
  final pdf = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(pdf.length);
    pdf.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xref = pdf.length;
  pdf.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    pdf.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  pdf.write('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
      'startxref\n$xref\n%%EOF\n');
  return latin1.encode(pdf.toString());
}
