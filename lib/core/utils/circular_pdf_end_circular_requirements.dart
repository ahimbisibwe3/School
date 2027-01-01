part of 'result_pdf.dart';

/// Section 4: the items to bring, as a table. Classes with the same list share
/// one table; otherwise each group gets its own, named above it.
void _circularRequirements(
  _ResultLayout page,
  int number,
  List<CircularClass> blocks,
) {
  _numbered(page, number, 'Student requirements');
  final groups = _sameBy(
    blocks,
    (b) => [for (final r in b.requirements) '${r.name}|${r.quantity}']
        .join('\n'),
  );
  var any = false;
  for (final group in groups) {
    final items = group.first.requirements;
    if (items.isEmpty) continue;
    any = true;
    if (groups.length > 1) {
      _para(page, [('${_who(group, blocks.length)}:', true)], after: 2);
    }
    _table(page, (595 - 360) ~/ 2, [230, 130], [
      [const _Cell('ITEM', bold: true), const _Cell('QUANTITY REQUIRED', bold: true)],
      for (final r in items) [_Cell(r.name, left: true), _Cell(r.quantity)],
    ]);
  }
  if (!any) _para(page, [('None.', false)]);
}

/// Section 5.
void _circularPayment(_ResultLayout page, int number, CircularPayment pay) {
  _numbered(page, number, 'Mode of payment');
  if (pay.noCash) {
    _para(page, [
      (
        "PLEASE NOTE THAT CASH PAYMENTS WILL NOT BE ACCEPTED AT THE BURSAR'S "
            'OFFICE.',
        true,
      ),
    ]);
  }
  final bank = pay.bankName.trim();
  final account = pay.accountNumber.trim();
  final holder = pay.accountName.trim();
  final spans = <_Span>[];
  if (pay.schoolPay) {
    spans
      ..add(('All school fee payments should be made through the student', false))
      ..add(('SCHOOL PAY CODES.', true));
  }
  if (bank.isNotEmpty || account.isNotEmpty) {
    spans.add((
      pay.schoolPay
          ? 'Alternatively, payments can be made to our '
          : 'Payments can be made to our ',
      false,
    ));
    if (bank.isNotEmpty) spans.add(('$bank school account', false));
    if (account.isNotEmpty) {
      spans
        ..add((bank.isEmpty ? 'school account number' : 'number', false))
        ..add((account, true));
    }
    if (holder.isNotEmpty) spans.add(('under $holder.', false));
  }
  if (spans.isNotEmpty) _para(page, spans);
  _para(page, [
    (
      'Kindly ensure that all payments are made within the stipulated '
          'deadlines to avoid any inconvenience.',
      false,
    ),
  ]);
}
