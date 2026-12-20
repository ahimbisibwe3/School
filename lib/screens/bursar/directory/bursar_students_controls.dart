// ignore_for_file: invalid_use_of_protected_member
part of 'bursar_students_screen.dart';

extension _BursarControls on _BursarStudentsScreenState {
  Widget _controls(BuildContext context, List<StudentEntry> base) {
    final semesters = StudentListing.semestersOf(base);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DropdownButton<StudentSort>(
            value: _sort,
            items: [
              for (final s in StudentSort.values)
                DropdownMenuItem(value: s, child: Text('Sort: ${s.label}')),
            ],
            onChanged: (v) => setState(() => _sort = v ?? _sort),
          ),
          IconButton(
            tooltip: _descending ? 'Descending' : 'Ascending',
            icon: Icon(_descending ? Icons.arrow_downward : Icons.arrow_upward),
            onPressed: () => setState(() => _descending = !_descending),
          ),
          if (semesters.length > 1)
            DropdownButton<({int year, int semester})?>(
              value: _semester,
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Current semester'),
                ),
                for (final s in semesters)
                  DropdownMenuItem(
                    value: s,
                    child: Text('Year ${s.year}, Sem ${s.semester}'),
                  ),
              ],
              onChanged: (v) => setState(() => _semester = v),
            ),
          ActionChip(
            avatar: const Icon(Icons.tune, size: 18),
            label: Text(_rangeText()),
            onPressed: () => _askRange(context),
          ),
          for (final status in [null, ...FeeStatus.values])
            ChoiceChip(
              label: Text(status?.label ?? 'All'),
              selected: _status == status,
              onSelected: (_) => setState(() => _status = status),
            ),
        ],
      ),
    );
  }

  String _rangeText() {
    if (_range.isAny) return 'Balance range';
    final low = _range.min == null ? 'any' : formatUgx(_range.min!);
    final high = _range.max == null ? 'any' : formatUgx(_range.max!);
    return '$low to $high';
  }

  /// Minimum and maximum balance; a negative balance is an overpayment.
  Future<void> _askRange(BuildContext context) async {
    final low = TextEditingController(text: _range.min?.toString() ?? '');
    final high = TextEditingController(text: _range.max?.toString() ?? '');
    final result = await showDialog<BalanceRange>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Balance range'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: low,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: const InputDecoration(
                labelText: 'From (UGX, leave empty for any)',
              ),
            ),
            TextField(
              controller: high,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: const InputDecoration(
                labelText: 'To (UGX, leave empty for any)',
                helperText: 'Below 0 means paid more than the tuition.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, BalanceRange.any),
            child: const Text('Clear'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialog,
              BalanceRange(
                min: parseUgx(low.text, allowNegative: true),
                max: parseUgx(high.text, allowNegative: true),
              ),
            ),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    low.dispose();
    high.dispose();
    if (result != null && mounted) setState(() => _range = result);
  }
}
