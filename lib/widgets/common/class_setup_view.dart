import 'package:material_ui/material_ui.dart';

import '../../core/utils/money.dart';
import '../../data/models/class_setup.dart';

/// What the Bursar set for a class, read-only: the fee lines with their total,
/// and the items to bring. Used where the Registrar and the Bursar review an
/// admission letter, which carries these values exactly.
class ClassSetupView extends StatelessWidget {
  final ClassSetup? setup;
  const ClassSetupView({super.key, required this.setup});

  @override
  Widget build(BuildContext context) {
    final setup = this.setup;
    final style = Theme.of(context).textTheme;
    if (setup == null) {
      return const Text(
        'The Bursar has not set up this class yet. The letter cannot be '
        'sent until the Bursar does.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Fees (set by the Bursar)', style: style.titleSmall),
        for (final line in setup.shownLines)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(line.name), Text(formatUgx(line.amount))],
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Total', style: style.titleSmall),
            Text(formatUgx(setup.tuition), style: style.titleSmall),
          ],
        ),
        if (setup.requirements.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Requirements (set by the Bursar)', style: style.titleSmall),
          for (final r in setup.requirements) Text('${r.name}: ${r.quantity}'),
        ],
        if (setup.newStudentItems.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Extra items for new students', style: style.titleSmall),
          for (final r in setup.newStudentItems)
            Text('${r.name}: ${r.quantity}'),
        ],
        const SizedBox(height: 8),
        Text(
          setup.autoConfirm
              ? 'The Bursar lets the Registrar send letters for this class '
                  'without confirming each one.'
              : 'The Bursar confirms each letter for this class before it is sent.',
          style: style.bodySmall,
        ),
      ],
    );
  }
}
