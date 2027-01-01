// ignore_for_file: invalid_use_of_protected_member
part of 'student_draft_screen.dart';

extension _StudentDraftSectionsChildren on _StudentDraftScreenState {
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
}
