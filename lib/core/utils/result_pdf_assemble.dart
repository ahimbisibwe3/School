part of 'result_pdf.dart';

Uint8List _assemble(
  List<String> pages,
  Map<String, (Uint8List, (int, int))> pictures, {
  bool serif = false,
}) {
  final font = '<< /Type /Font /Subtype /Type1 /Encoding /WinAnsiEncoding '
      '/BaseFont ${serif ? '/Times' : '/Helvetica'}';
  // Objects 1-4 fixed, then page and content pairs, then the pictures.
  final names = pictures.keys.toList();
  final images = names.isEmpty
      ? ''
      : ' /XObject << ${[
          for (var i = 0; i < names.length; i++)
            '/${names[i]} ${5 + pages.length * 2 + i} 0 R',
        ].join(' ')} >>';
  final kids = [
    for (var i = 0; i < pages.length; i++) '${5 + i * 2} 0 R',
  ].join(' ');
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [$kids] /Count ${pages.length} >>',
    serif ? '$font-Roman >>' : '$font >>',
    '$font-Bold >>',
    for (var i = 0; i < pages.length; i++) ...[
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
          '/Resources << /Font << /F1 3 0 R /F2 4 0 R >>$images >> '
          '/Contents ${6 + i * 2} 0 R >>',
      '<< /Length ${pages[i].length} >>\nstream\n${pages[i]}endstream',
    ],
    for (final (bytes, (width, height)) in pictures.values)
      '<< /Type /XObject /Subtype /Image /Width $width /Height $height '
          '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode '
          '/Length ${bytes.length} >>\n'
          // One character for each byte, as latin1 writes them back.
          'stream\n${latin1.decode(bytes)}\nendstream',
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

/// Escapes a PDF string; unsupported characters become "?".
String _pdfText(String value) {
  final plain = value
      .replaceAll(RegExp('[–—]'), '-')
      .replaceAll(RegExp('[‘’]'), "'")
      .replaceAll(RegExp('[“”]'), '"');
  return String.fromCharCodes([
    for (final c in plain.runes)
      c == 0x2015
          ? 151
          : (c >= 32 && c < 127) || (c >= 160 && c <= 255)
              ? c
              : 63,
  ]).replaceAllMapped(RegExp(r'[\\()]'), (m) => '\\${m[0]}');
}
