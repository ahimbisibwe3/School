part of 'fee_slips.dart';

List<SlipLine> _header(SchoolBio? bio, String title) {
  final name = (bio?.name ?? '').trim();
  final accreditation = bio?.accreditationLine ?? '';
  final contact = [bio?.address ?? '', bio?.phone ?? '']
      .where((s) => s.trim().isNotEmpty)
      .join('  |  ');
  return [
    SlipLine(name.isEmpty ? 'configsch' : name,
        size: 18, bold: true, gap: 24),
    if (accreditation.isNotEmpty) SlipLine(accreditation, size: 9, gap: 14),
    if (contact.isNotEmpty) SlipLine(contact, size: 9, gap: 14),
    const SlipLine.space(14),
    SlipLine(title, size: 14, bold: true, gap: 26),
  ];
}

/// Everything paid for one semester, oldest first, with the balance.
List<SlipLine> statementLines(FeeView view, SchoolBio? bio, DateTime issued) {
  final fee = view.fee;
  final payments = inOrder(view.payments);
  return [
    ..._header(bio, 'Fee statement'),
    ..._student(fee),
    SlipLine('Tuition: ${formatUgx(fee.tuition)}'),
    if (fee.broughtForward > 0)
      SlipLine('Brought forward: ${formatUgx(fee.broughtForward)}'),
    SlipLine('Total due: ${formatUgx(fee.demand)}', bold: true, gap: 26),
    const SlipLine('Payments', bold: true, size: 12, gap: 20),
    if (payments.isEmpty) const SlipLine('No payments recorded.'),
    for (final p in payments)
      SlipLine('${p.when == null ? '-' : _when.format(p.when!)}  '
          '${p.method.label}  ${p.reference}  ${formatUgx(p.amount)}'),
    const SlipLine.space(10),
    SlipLine('Total paid: ${formatUgx(fee.paid)}'),
    SlipLine('${fee.balance < 0 ? 'Credit' : 'Balance'}: '
        '${formatUgx(fee.balance.abs())}', bold: true),
    SlipLine('Status: ${fee.status.label}', gap: 26),
    SlipLine('Date issued: ${_day.format(issued)}', gap: 26),
    const SlipLine('Valid with the school stamp.', size: 9),
  ];
}
