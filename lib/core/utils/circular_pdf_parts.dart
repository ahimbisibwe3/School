part of 'result_pdf.dart';

/// "18th DECEMBER, 2026" from the circular's id, which starts with its date.
void _circularDate(_ResultLayout page, Circular circular) {
  final m = RegExp(r'^(\d{4})(\d{2})(\d{2})-').firstMatch(circular.semester);
  if (m == null) return;
  final month = int.parse(m[2]!);
  final day = int.parse(m[3]!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return;
  page.need(24);
  final suffix = _ordinalSuffix(day);
  final tail = ' ${_months[month - 1].toUpperCase()}, ${m[1]}';
  page.pages.last.writeln(
    'BT /F2 11 Tf $_left ${page.y} Td ($day) Tj '
    '/F2 7 Tf 4 Ts ($suffix) Tj 0 Ts /F2 11 Tf (${_pdfText(tail)}) Tj ET',
  );
  page.y -= 24;
}

