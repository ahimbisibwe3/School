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

  List<Widget> _children(BuildContext context) => [
    TextField(
      controller: _title,
      decoration: const InputDecoration(labelText: 'Title'),
    ),
    _gap(),
    TextField(
      controller: _intro,
      maxLines: null,
      decoration: const InputDecoration(labelText: 'Opening words'),
    ),
    _gap(),
    TextField(
      controller: _block.label,
      decoration: const InputDecoration(labelText: 'Class heading'),
    ),
    ..._bioPart(context),
    ..._beforePart(context),
    ..._part('fees', [
      ..._rows(_block.lines, 'Fee', 'Amount (UGX)', number: true),
      _add('Add a fee line', _block.lines, max: 30),
      Text('Total ${formatUgx(_block.total)}'),
    ]),
    ..._part('plan', [
      TextField(
        controller: _block.startMinimum,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Minimum at the start (UGX)',
        ),
      ),
      _gap(),
      ..._rows(_block.instalments, 'Amount (UGX)', 'Due (YYYY-MM-DD)',
          date: true),
      _add('Add an instalment', _block.instalments, max: 6),
      TextField(
        controller: _block.clearBy,
        decoration: const InputDecoration(labelText: 'Clear the rest by'),
      ),
    ]),
    ..._part('requirements', [
      ..._rows(_block.requirements, 'Item', 'Quantity'),
      _add('Add a requirement', _block.requirements),
    ]),
    ..._part('payment', [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Pay by SchoolPay'),
        value: _schoolPay,
        onChanged: (v) => setState(() => _schoolPay = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('No cash at the Bursar'),
        value: _noCash,
        onChanged: (v) => setState(() => _noCash = v),
      ),
      TextField(
        controller: _bank,
        decoration: const InputDecoration(labelText: 'Bank'),
      ),
      _gap(),
      TextField(
        controller: _accountName,
        decoration: const InputDecoration(labelText: 'Account name'),
      ),
      _gap(),
      TextField(
        controller: _accountNumber,
        decoration: const InputDecoration(labelText: 'Account number'),
      ),
    ]),
    ..._part('reporting', [
      TextField(
        controller: _date,
        decoration: const InputDecoration(
          labelText: 'Reporting date (YYYY-MM-DD)',
        ),
      ),
      _gap(),
      TextField(
        controller: _time,
        decoration: const InputDecoration(labelText: 'Time (HH:mm)'),
      ),
      _gap(),
      TextField(
        controller: _note,
        decoration: const InputDecoration(labelText: 'Note'),
      ),
    ]),
    const Divider(height: 32),
    TextField(
      controller: _closing,
      maxLines: null,
      decoration: const InputDecoration(labelText: 'Closing words'),
    ),
    for (final p in _problems)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          p,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
    const SizedBox(height: 24),
    FilledButton(
      onPressed: _save,
      child: Text(widget.correcting ? 'Done' : 'Use this circular'),
    ),
  ];

  List<Widget> _bioPart(BuildContext context) => [
    const Divider(height: 32),
    Text(
      'About the student',
      style: Theme.of(context).textTheme.titleMedium,
    ),
    for (final b in _bio)
      Row(
        key: ObjectKey(b),
        children: [
          Switch(value: b.on, onChanged: (v) => setState(() => b.on = v)),
          Expanded(
            flex: 2,
            child: TextField(
              controller: b.label,
              decoration: const InputDecoration(labelText: 'Detail'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: TextField(
              controller: b.value,
              decoration: const InputDecoration(labelText: 'Value'),
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close),
            onPressed: () => setState(() {
              _bio.remove(b);
              b.dispose();
            }),
          ),
        ],
      ),
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: _bio.length < 20
            ? () => setState(() {
                _bio.add(_BioBox(const DraftBioRow(label: '', value: '')));
              })
            : null,
        icon: const Icon(Icons.add),
        label: const Text('Add a detail'),
      ),
    ),
  ];

  List<Widget> _beforePart(BuildContext context) => _part('before', [
    if (widget.suggestion?.hasRecords == true)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          'Suggested from the records'
          '${widget.suggestion?.tuitionFrom == null ? '' : ' (${widget.suggestion?.tuitionFrom})'}. '
          'Check it and change what is wrong.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    if (!_balanceOn)
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton(
          onPressed: () => setState(() => _balanceOn = true),
          child: const Text('Fill in what he owes from before'),
        ),
      )
    else ...[
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('No tuition behind'),
        value: _tuitionClear,
        onChanged: (v) => setState(() => _tuitionClear = v ?? false),
      ),
      if (!_tuitionClear)
        TextField(
          controller: _owed,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Tuition still owed (UGX)',
          ),
        ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('No requirements behind'),
        value: _itemsClear,
        onChanged: (v) => setState(() => _itemsClear = v ?? false),
      ),
      if (!_itemsClear) ...[
        ..._rows(_owedItems, 'Item', 'How many', number: true),
        _add('Add an item', _owedItems),
      ],
    ],
  ]);
}
