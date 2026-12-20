part of 'bursar_fee_detail_screen.dart';

extension _BursarFeeDetailTuitionHistory on _BursarFeeDetailScreenState {
  /// Every change of this record's tuition, newest first. Shown only once
  /// there has been one.
  Widget _tuitionHistory() => StreamBuilder<List<TuitionChange>>(
        stream: _tuitionChanges,
        builder: (context, snapshot) {
          final changes = snapshot.data ?? [];
          if (snapshot.hasError || changes.isEmpty) {
            return const SizedBox.shrink();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(height: 32),
              Text(
                'Tuition history',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final c in changes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${formatUgx(c.from)} → ${formatUgx(c.to)}'),
                  subtitle: Text(
                    c.reason +
                        (c.recordedAt == null
                            ? ''
                            : '\n${DateFormat('d MMM yyyy, HH:mm').format(c.recordedAt!)}'),
                  ),
                ),
            ],
          );
        },
      );
}
