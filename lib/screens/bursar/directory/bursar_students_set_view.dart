// ignore_for_file: invalid_use_of_protected_member
part of 'bursar_students_screen.dart';

extension _BursarSetView on _BursarStudentsScreenState {
  /// Inside a set: its classes, then the students of the chosen class.
  Widget _setView(BuildContext context, SetGroup group) {
    final classes = group.classes;
    final type = classes.containsKey(_class) ? _class : null;
    final base = type == null ? group.entries : classes[type]!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All classes'),
                  selected: type == null,
                  onSelected: (_) => _pickClass(null),
                ),
                for (final t in classes.keys)
                  ChoiceChip(
                    label: Text(kTrackDefinitions[t]!.label.split(' – ').last),
                    selected: type == t,
                    onSelected: (_) => _pickClass(t),
                  ),
              ],
            ),
          ),
        ),
        Expanded(child: _studentList(context, base)),
      ],
    );
  }

  /// Filters, sorts and lists [base], with the totals of what is shown.
  Widget _studentList(BuildContext context, List<StudentEntry> base) {
    final pick = _pick;
    final shown = StudentListing.sorted(
      StudentListing.inBalanceRange(
        StudentListing.withFeeStatus(base, _status, pick: pick),
        _range,
        pick: pick,
      ),
      _sort,
      descending: _descending,
      pick: pick,
    );
    final fees = [
      for (final e in shown)
        if (pick(e) != null) pick(e)!,
    ];
    final collected = fees.fold<int>(0, (sum, f) => sum + f.paid);
    // An overpayment by one student does not reduce what others owe.
    final owed = fees.fold<int>(
      0,
      (sum, f) => sum + (f.balance > 0 ? f.balance : 0),
    );
    return Column(
      children: [
        _controls(context, base),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '${shown.length} students · Paid ${formatUgx(collected)} · '
            'Owed ${formatUgx(owed)}',
            textAlign: TextAlign.center,
          ),
        ),
        TextButton.icon(
          onPressed: fees.isEmpty
              ? null
              : () => saveToPhone(
                    context,
                    'fees-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.csv',
                    feesCsv(fees),
                  ),
          icon: const Icon(Icons.download),
          label: const Text('Export CSV'),
        ),
        const Divider(height: 1),
        Expanded(
          child: shown.isEmpty
              ? const AppEmptyState(
                  icon: Icons.search_off,
                  title: 'No students match',
                  message: 'Change the search or the filters.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: shown.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) => _tile(context, shown[i]),
                ),
        ),
      ],
    );
  }
}
