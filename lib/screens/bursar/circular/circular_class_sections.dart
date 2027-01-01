// ignore_for_file: invalid_use_of_protected_member
part of 'circular_class_screen.dart';

extension _CircularClassSections on _CircularClassScreenState {
  Widget _heading(String text, {Widget? trailing}) => Row(
    children: [
      Expanded(
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      ),
      if (trailing != null) trailing,
    ],
  );

  Widget _add(String label, List<DraftPair> into, {int max = 40}) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: _canEdit && into.length < max
          ? () => setState(() => into.add(DraftPair()))
          : null,
      icon: const Icon(Icons.add),
      label: Text(label),
    ),
  );

  List<Widget> _rows(
    List<DraftPair> rows,
    String first,
    String second, {
    bool number = false,
    bool date = false,
  }) => [
    for (final p in rows)
      PairRow(
        key: ObjectKey(p),
        first: p.first,
        second: p.second,
        firstLabel: first,
        secondLabel: second,
        secondIsNumber: number,
        secondIsDate: date,
        dateStart: _semesterStart,
        onChanged: (_) => setState(() {}),
        onRemove: _canEdit ? () => setState(() => rows.remove(p)) : null,
      ),
  ];

  List<Widget> _lines(BuildContext context) => [
    _heading('Fee lines', trailing: Text('Total ${formatUgx(_draft.total)}')),
    ..._rows(_draft.lines, 'Fee', 'Amount (UGX)', number: true),
    _add('Add a fee line', _draft.lines, max: 30),
  ];

  List<Widget> _plan(BuildContext context) => [
    _heading('Payment plan'),
    TextField(
      controller: _draft.startMinimum,
      enabled: _canEdit,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'Minimum at the start (UGX)',
      ),
    ),
    const SizedBox(height: 8),
    ..._rows(_draft.instalments, 'Amount (UGX)', 'Due (YYYY-MM-DD)',
        date: true),
    _add('Add an instalment', _draft.instalments, max: 6),
    TextField(
      controller: _draft.clearBy,
      enabled: _canEdit,
      decoration: const InputDecoration(
        labelText: 'Clear the rest by',
        hintText: 'before examinations',
      ),
    ),
  ];

  List<Widget> _requirements(BuildContext context) => [
    _heading('Requirements'),
    ..._rows(_draft.requirements, 'Item', 'Quantity'),
    _add('Add a requirement', _draft.requirements),
    if (_year == 1 && _semester == 1)
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _canEdit ? _addNewStudentItems : null,
          icon: const Icon(Icons.playlist_add),
          label: const Text('Add new-student items'),
        ),
      ),
  ];
}
