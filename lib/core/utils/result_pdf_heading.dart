part of 'result_pdf.dart';

void _drawHeading(
  _ResultLayout page,
  ResultDocument document,
  (int, int)? size,
  (int, int)? photoSize,
) {
  final wording = document.wording;
  final headingX = size == null ? _left : _besideLogo;
  if (size != null) {
    page.pages.last.writeln(
      'q $_logoSide 0 0 $_logoSide $_left '
      '${_top + 14 - _logoSide} cm /Logo Do Q',
    );
  }
  if (photoSize != null) {
    page.pages.last.writeln(
      'q $_photoSide 0 0 $_photoSide ${545 - _photoSide} '
      '${_top + 14 - _photoSide} cm /Photo Do Q',
    );
  }
  page.text(wording['schoolName'] ?? '', size: 18, bold: true, x: headingX);
  page.text(wording['motto'] ?? '', bold: true, x: headingX);
  for (final key in ['address', 'contact', 'accreditation']) {
    page.text(wording[key] ?? '', x: headingX);
  }
  // The line under the heading must clear the badge.
  if (size != null && page.y > _top - _logoSide) page.y = _top - _logoSide;
  if (photoSize != null && page.y > _top - _photoSide) {
    page.y = _top - _photoSide;
  }
  page.right = 545;
  page.y -= 10;
  page.rule();
  page.y -= 14;
  page.text(document.title, size: 14, bold: true);
  page.y -= 6;
  for (final detail in document.details) {
    if (detail.value.trim().isNotEmpty) {
      page.text('${detail.label}: ${detail.value}', size: 11);
    }
  }
}
