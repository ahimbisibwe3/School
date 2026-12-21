part of 'result_pdf.dart';

void _heading(_ResultLayout page, String text) {
  // Never leave a heading alone at the foot of a page.
  page.need(70);
  page.y -= 8;
  final n = page.sectionNo;
  if (n != null) {
    page.sectionNo = n + 1;
    text = '${n + 1}. ${text.replaceFirst(RegExp(r'^\d+\. '), '')}';
  }
  page.text(text, size: 11, bold: true);
}

/// A label on the left and an amount against the right margin.
void _amountRow(
  _ResultLayout page,
  String label,
  int amount, {
  bool bold = false,
}) {
  page.need(16);
  final text = _grouped(amount);
  page.put(label, _left, 10, bold);
  page.put(text, 545 - _width(text, 10), 10, bold);
  page.y -= 15;
}

void _circularHeading(
  _ResultLayout page,
  Circular circular,
  String school,
  (int, int)? size,
) {
  final x = size == null ? _left : _besideLogo;
  if (size != null) {
    page.pages.last.writeln(
      'q $_logoSide 0 0 $_logoSide $_left '
      '${_top + 14 - _logoSide} cm /Logo Do Q',
    );
  }
  page.text(school, size: 16, bold: true, x: x);
  page.text('Communication from the Accounts Office', bold: true, x: x);
  page.text(circular.title, x: x);
  if (circular.isDraft) page.text('DRAFT - not yet published', x: x);
  if (size != null && page.y > _top - _logoSide) page.y = _top - _logoSide;
  page.y -= 6;
  page.rule();
  page.y -= 12;
  if (circular.intro.trim().isNotEmpty) page.text(circular.intro);
}

void _circularStudent(
  _ResultLayout page,
  String name,
  String? code,
  CarriedBalance? balance, {
  List<(String, String)> bio = const [],
}) {
  _heading(page, '1. Student details and balance from before');
  if (bio.isEmpty) {
    page.text('Name: $name');
    if (code != null) page.text('Payment code: $code');
  } else {
    for (final (label, value) in bio) {
      page.text('$label: $value');
    }
  }
  if (balance == null) return;
  if (balance.isClear) {
    page.text('Nothing is behind from the previous semester.');
    return;
  }
  if (!balance.tuitionClear) {
    _amountRow(page, 'Tuition behind (UGX)', balance.tuitionBehind);
  }
  for (final item in balance.requirementsBehind) {
    page.text('Requirement behind: ${item.name} x ${item.quantity}');
  }
}

void _circularFees(_ResultLayout page, CircularClass block) {
  _heading(page, '2. School fees: ${block.label}');
  for (final line in block.lines) {
    _amountRow(page, line.name, line.amount);
  }
  page.rule();
  page.y -= 8;
  _amountRow(page, 'Total (UGX)', block.total, bold: true);
}

void _circularPlan(_ResultLayout page, CircularClass block) {
  _heading(page, '3. Payment guidelines');
  _amountRow(
    page,
    'At least, at the start of the semester',
    block.plan.startMinimum,
  );
  for (final i in block.plan.instalments) {
    _amountRow(page, 'By ${_day(i.due)}', i.amount);
  }
  if (block.plan.clearBy.trim().isNotEmpty) {
    page.text('Clear the rest ${block.plan.clearBy.trim()}.');
  }
}
