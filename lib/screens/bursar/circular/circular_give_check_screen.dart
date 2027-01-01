import 'package:material_ui/material_ui.dart';

import '../../../core/utils/money.dart';
import '../../../data/models/circular.dart';
import '../../../data/models/give_preview.dart';

/// The last look before "Give all": who the circular is for, who receives it,
/// the totals, and the balances filled in from the records, highlighted so the
/// Bursar can look at each. Pops true only when he confirms.
class CircularGiveCheckScreen extends StatelessWidget {
  final Circular circular;
  final GivePreview preview;

  const CircularGiveCheckScreen({
    super.key,
    required this.circular,
    required this.preview,
  });

  String get _scope => switch (circular.scope) {
        CircularScope.schoolClass => 'Class ${circular.target}',
        CircularScope.classSet => 'Set ${circular.target}',
        CircularScope.student => 'One student',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = preview.autoFilled;
    return Scaffold(
      appBar: AppBar(title: const Text('Check before giving')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(circular.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(_scope),
          const SizedBox(height: 20),
          Text('Who receives it', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            '${preview.count} ${preview.count == 1 ? 'student' : 'students'} '
            'who have not got it yet.',
          ),
          for (final e in preview.perClass.entries)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(e.key.label),
              subtitle: Text('Fees ${formatUgx(e.key.total)} each'),
              trailing: Text('${e.value}'),
            ),
          const Divider(height: 32),
          Text('Totals', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('Fees this semester: ${formatUgx(preview.feesTotal)}'),
          Text('Carried from before: ${formatUgx(preview.arrearsTotal)}'),
          if (fill.isNotEmpty) ...[
            const Divider(height: 32),
            Text(
              'Filled in from the records: please check',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'These balances were not saved by you. They are worked out from '
              'each student\'s earlier fee records and circulars.',
            ),
            const SizedBox(height: 8),
            for (final r in fill)
              Card(
                color: Colors.amber.withValues(alpha: 0.18),
                child: ListTile(
                  title: Text(r.fee.name),
                  subtitle: Text([
                    if (r.balance!.tuitionBehind > 0)
                      'Tuition behind ${formatUgx(r.balance!.tuitionBehind)}'
                          '${r.balanceFrom == null ? '' : ' (${r.balanceFrom})'}',
                    if (r.balance!.requirementsBehind.isNotEmpty)
                      'Requirements: ${[
                        for (final i in r.balance!.requirementsBehind)
                          '${i.quantity} ${i.name}',
                      ].join(', ')}',
                  ].join('\n')),
                  isThreeLine: r.balance!.tuitionBehind > 0 &&
                      r.balance!.requirementsBehind.isNotEmpty,
                ),
              ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed:
                preview.count == 0 ? null : () => Navigator.pop(context, true),
            icon: const Icon(Icons.send),
            label: Text('Give to ${preview.count}'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }
}
