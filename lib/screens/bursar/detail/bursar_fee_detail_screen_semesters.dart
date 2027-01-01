part of 'bursar_fee_detail_screen.dart';

extension _FeeDetailSemesters on _BursarFeeDetailScreenState {
  /// One chip per semester on file, then the totals over all of them.
  Widget _semesterPicker() => StreamBuilder<List<StudentFee>>(
        stream: _semesters,
        builder: (context, snapshot) {
          final all = snapshot.data ?? [];
          if (all.length < 2) return const SizedBox.shrink();
          final totals = feeTotals(all);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final f in all)
                    ChoiceChip(
                      label: Text('Y${f.year} S${f.semester}'),
                      selected: f.id == _feeId,
                      onSelected: (_) => _select(f.id),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'All semesters: tuition ${formatUgx(totals.tuition)} · '
                'paid ${formatUgx(totals.paid)} · '
                '${totals.balance < 0 ? 'credit' : 'balance'} '
                '${formatUgx(totals.balance.abs())}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      );
}
