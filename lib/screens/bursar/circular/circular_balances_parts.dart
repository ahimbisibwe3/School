// ignore_for_file: invalid_use_of_protected_member
part of 'circular_balances_screen.dart';

extension _CircularBalancesParts on _CircularBalancesScreenState {
  Widget _content(BuildContext context, List<BalanceRow> rows, bool draft) {
    final shown = filterRows(rows, _query, _filter);
    final unset = tickAll(widget.semester, rows);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${rows.length} students, ${unset.length} not set yet'),
              if (draft) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _busy || unset.isEmpty
                      ? null
                      : () => _tickAll(unset),
                  icon: const Icon(Icons.done_all),
                  label: const Text('Tick all: nothing behind'),
                ),
              ] else
                const Text('Published, so these cannot be changed.'),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Search name or payment code',
                  prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final f in BalanceFilter.values)
                    ChoiceChip(
                      label: Text(f.label),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            children: [for (final r in shown) _tile(context, r, draft)],
          ),
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, BalanceRow r, bool draft) {
    final s = r.saved;
    final text = s == null
        ? 'Not set'
        : s.isClear
        ? 'Nothing behind'
        : [
            if (!s.tuitionClear) 'Tuition behind',
            if (!s.requirementsClear)
              '${s.requirementsBehind.length} item(s) behind',
          ].join(', ');
    return ListTile(
      title: Text(r.name),
      subtitle: Text('${r.paymentNumber} \u00b7 $text'),
      trailing: Icon(
        s == null
            ? Icons.help_outline
            : s.isClear
            ? Icons.check_circle
            : Icons.warning_amber,
      ),
      onTap: draft && !_busy ? () => _edit(r) : null,
    );
  }
}
