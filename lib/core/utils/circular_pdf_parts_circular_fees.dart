part of 'result_pdf.dart';

/// Section 2: one table for all the classes, a column for each.
void _circularFees(
  _ResultLayout page,
  int number,
  List<CircularClass> blocks,
) {
  _numbered(page, number, 'School fees structure');
  _para(
    page,
    [
      (
        blocks.length > 1
            ? 'The following fees apply to the respective programmes and '
                'study periods:'
            : 'The following fees apply to ${blocks.first.label}:',
        false,
      ),
    ],
    after: 4,
  );
  const perTable = 6;
  for (var start = 0; start < blocks.length; start += perTable) {
    final group = blocks.skip(start).take(perTable).toList();
    var column = 345 ~/ group.length;
    if (column < 54) column = 54;
    if (column > 90) column = 90;
    final widths = [495 - column * group.length, for (final _ in group) column];
    final names = <String>[];
    for (final b in group) {
      for (final l in b.lines) {
        if (!names.contains(l.name)) names.add(l.name);
      }
    }
    final tuition = names.firstWhere(
      (n) => n.trim().toLowerCase() == 'tuition',
      orElse: () => '',
    );
    final others = [
      for (final n in names)
        if (n != tuition) n,
    ];
    List<_Cell> row(String label, bool bold) => [
          _Cell(label, bold: bold, left: true),
          for (final b in group)
            () {
              final found = b.lines.where((l) => l.name == label);
              return _Cell(
                found.isEmpty ? '\u2015' : _grouped(found.first.amount),
                bold: bold,
              );
            }(),
        ];
    _table(page, _left, widths, [
      [
        const _Cell('ITEM', bold: true),
        for (final b in group) _Cell(b.label, bold: true),
      ],
      if (tuition.isNotEmpty) row(tuition, false),
      if (tuition.isNotEmpty && others.isNotEmpty)
        [
          const _Cell('FUNCTIONAL FEES', bold: true, left: true),
          for (final _ in group) const _Cell(''),
        ],
      for (final n in others) row(n, false),
      [
        const _Cell('GRAND TOTAL', bold: true, left: true),
        for (final b in group) _Cell(_grouped(b.total), bold: true),
      ],
    ]);
  }
}
