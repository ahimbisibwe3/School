// ignore_for_file: invalid_use_of_protected_member
part of 'student_draft_screen.dart';

extension _StudentDraftSections on _StudentDraftScreenState {
  Widget _gap() => const SizedBox(height: 12);

  /// A part that can be left out: its heading with a switch, and its
  /// contents only while it stays in.
  List<Widget> _part(String key, List<Widget> children, {Widget? trailing}) {
    final style = Theme.of(context).textTheme.titleMedium;
    return [
      const Divider(height: 32),
      Row(
        children: [
          Expanded(child: Text(StudentDraft.sections[key]!, style: style)),
          if (trailing != null) trailing,
          Switch(
            value: _has(key),
            onChanged: (v) => setState(() {
              if (v) {
                _removed.remove(key);
              } else {
                _removed.add(key);
              }
            }),
          ),
        ],
      ),
      if (_has(key))
        ...children
      else
        Text(
          'Left out of this circular.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
    ];
  }

  Widget _add(String label, List<DraftPair> into, {int max = 40}) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: into.length < max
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
        onChanged: (_) => setState(() {}),
        onRemove: () => setState(() => rows.remove(p)),
      ),
  ];
}
