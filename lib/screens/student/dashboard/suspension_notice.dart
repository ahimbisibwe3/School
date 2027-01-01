import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../data/models/suspension.dart';

/// Shown at the top of the student's home while they are sent home: how long,
/// the return date, who must come with them and what to bring.
class SuspensionNotice extends StatelessWidget {
  final Suspension suspension;
  const SuspensionNotice({super.key, required this.suspension});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(color: scheme.onErrorContainer);
    final days = suspension.days == 1 ? '1 day' : '${suspension.days} days';
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(AppIcons.shield, color: scheme.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sent home',
                    style: style.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text('Reason: ${suspension.reason}', style: style),
                  Text('Stay home for $days.', style: style),
                  Text('Return on ${suspension.returnDate}.', style: style),
                  Text(
                    'Come with: ${suspension.accompaniedBy}',
                    style: style,
                  ),
                  Text('Bring: ${suspension.bring}', style: style),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
