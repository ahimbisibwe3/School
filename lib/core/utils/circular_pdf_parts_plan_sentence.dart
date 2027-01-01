part of 'result_pdf.dart';

/// What a plan asks of [group], in the words of the printed circular.
String _planSentence(CircularPlan plan) {
  final parts = <String>[];
  if (plan.startMinimum > 0) {
    parts.add(
      'are required to pay UGX ${_grouped(plan.startMinimum)} at the '
      'beginning of the semester on top of any balances from the previous '
      'semester.',
    );
  }
  final due = [
    for (final i in plan.instalments)
      'UGX ${_grouped(i.amount)} shall be paid before ${_ordinalDay(i.due)}',
  ];
  final clear = plan.clearBy.trim();
  if (due.isNotEmpty) {
    final first = parts.isEmpty ? '' : 'An additional ';
    final body = due.length == 1
        ? due.first
        : '${due.sublist(0, due.length - 1).join(', ')} and ${due.last}';
    parts.add(
      '$first$body'
      '${clear.isEmpty ? '.' : ', and the remaining balance must be cleared '
          '$clear.'}',
    );
  } else if (clear.isNotEmpty) {
    parts.add(
      'The remaining balance must be cleared $clear.',
    );
  }
  return parts.join(' ');
}

/// Section 3: one paragraph for each group of classes that pay the same way.
void _circularPlan(
  _ResultLayout page,
  int number,
  List<CircularClass> blocks,
) {
  _numbered(page, number, 'Payment guidelines');
  for (final group in _sameBy(blocks, (b) => b.plan.toMap().toString())) {
    final plan = group.first.plan;
    final sentence = _planSentence(plan);
    if (sentence.isEmpty) continue;
    final who = _who(group, blocks.length);
    _para(
      page,
      [
        if (plan.startMinimum > 0)
          ('$who $sentence', false)
        else
          (sentence, false),
      ],
    );
  }
}
