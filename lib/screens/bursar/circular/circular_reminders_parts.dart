// ignore_for_file: invalid_use_of_protected_member
part of 'circular_reminders_screen.dart';

extension _CircularRemindersParts on _CircularRemindersScreenState {
  /// Students who still owe something, each with the reminder that would be
  /// sent now.
  List<({StudentFee fee, CircularReminder reminder})> _pending() {
    final out = <({StudentFee fee, CircularReminder reminder})>[];
    for (final fee in _fees!) {
      CircularClass? block;
      for (final key
          in circularKeysFor(fee.programType, fee.year, fee.semester)) {
        for (final c in _classes!) {
          if (block == null && c.classKey == key) block = c;
        }
      }
      if (block == null) continue;
      final reminder = CircularReminder.compute(
        semester: widget.semester,
        paymentNumber: fee.paymentNumber,
        seq: (_sent[fee.paymentNumber]?.length ?? 0) + 1,
        classKey: block.classKey,
        tuition: fee.tuition,
        paid: fee.paid,
        required: block.requirements,
        receipt: _receipts[fee.paymentNumber],
        balance: _balances[fee.paymentNumber],
        note: _note.text,
      );
      if (!reminder.isEmpty &&
          reminder.seq <= CircularReminder.maxPerStudent) {
        out.add((fee: fee, reminder: reminder));
      }
    }
    return out;
  }

  Widget _content(
    BuildContext context,
    List<({StudentFee fee, CircularReminder reminder})> pending,
  ) {
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final p in pending)
        if (q.isEmpty ||
            p.fee.name.toLowerCase().contains(q) ||
            p.fee.paymentNumber.toLowerCase().contains(q))
          p,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${pending.length} students still owe something.'),
              TextField(
                controller: _note,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Note for the reminder (optional)',
                ),
                onChanged: (_) => setState(() {}),
              ),
              FilledButton.icon(
                onPressed: _busy || pending.isEmpty
                    ? null
                    : () => _send([for (final p in pending) p.reminder]),
                icon: const Icon(Icons.send),
                label: Text('Send to all ${pending.length}'),
              ),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Search name or payment code',
                  prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              for (final p in shown)
                ListTile(
                  title: Text(p.fee.name),
                  subtitle: Text(_summary(p)),
                  trailing: IconButton(
                    icon: const Icon(Icons.send),
                    tooltip: 'Send reminder',
                    onPressed: _busy ? null : () => _send([p.reminder]),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _summary(({StudentFee fee, CircularReminder reminder}) p) {
    final r = p.reminder;
    final sent = _sent[p.fee.paymentNumber]?.length ?? 0;
    return [
      p.fee.paymentNumber,
      if (r.tuitionOwed > 0) 'owes ${r.tuitionOwed}',
      if (r.tuitionBehind > 0) 'behind ${r.tuitionBehind}',
      if (r.requirementsMissing.isNotEmpty)
        '${r.requirementsMissing.length} requirements',
      if (sent > 0) '$sent sent',
    ].join(' · ');
  }

  Future<void> _send(List<CircularReminder> reminders) async {
    setState(() => _busy = true);
    await circularAction(
      context,
      () => _repository.sendReminders(reminders),
      done: reminders.length == 1
          ? 'Reminder sent.'
          : '${reminders.length} reminders sent.',
    );
    if (mounted) setState(() => _busy = false);
  }
}
