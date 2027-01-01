part of 'result_pdf.dart';

/// The letterhead: the badge at the left, the school's name and contact
/// lines centred beside it, then a heavy rule and a light one.
void _circularHeading(
  _ResultLayout page,
  Circular circular,
  String school,
  (int, int)? size, {
  String address = '',
  String phone = '',
  String email = '',
}) {
  final left = size == null ? _left : _besideLogo;
  if (size != null) {
    page.pages.last.writeln(
      'q $_logoSide 0 0 $_logoSide $_left '
      '${_top + 14 - _logoSide} cm /Logo Do Q',
    );
  }
  _para(
    page,
    [(school.toUpperCase(), true)],
    size: 22,
    left: left,
    center: true,
    after: 2,
  );
  for (final line in [address, phone, email]) {
    if (line.trim().isEmpty) continue;
    _para(
      page,
      [(line.trim(), true)],
      size: 11,
      left: left,
      center: true,
      after: 0,
    );
  }
  if (size != null && page.y > _top - _logoSide) page.y = _top - _logoSide;
  page.y -= 4;
  final y = page.y + 4;
  page.pages.last
    ..writeln('2.2 w $_left $y m 545 $y l S')
    ..writeln('0.8 w $_left ${y - 4} m 545 ${y - 4} l S');
  page.y -= 20;
  if (circular.isDraft) {
    _para(page, [('DRAFT - not yet published', true)], center: true);
  }
}
