import 'package:material_ui/material_ui.dart';

import '../../../data/models/publish_rules.dart';

/// What publishing would do, with the names, for the Registrar to read before
/// confirming: the headline, then each kind of automatic change with the
/// students it touches and why.
class PublishSummaryCard extends StatelessWidget {
  final PublishPlan plan;
  const PublishSummaryCard({super.key, required this.plan});

  static const _kinds = [
    PublishChange.pushback,
    PublishChange.termination,
    PublishChange.completed,
    PublishChange.retake,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final students = plan.work.length;
    final sittings = plan.work.fold(0, (n, o) => n + o.toPublish.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(plan.headline, style: theme.titleLarge),
        const SizedBox(height: 4),
        Text(
          '$students ${students == 1 ? 'student' : 'students'}, '
          '$sittings ${sittings == 1 ? 'sitting' : 'sittings'} to publish, '
          '${plan.missedPapers} missed '
          '${plan.missedPapers == 1 ? 'paper' : 'papers'} '
          '(registered, with no result).',
        ),
        for (final kind in _kinds)
          if (plan.withChange(kind).isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '${kind.label} (${plan.withChange(kind).length})',
              style: theme.titleMedium,
            ),
            for (final o in plan.withChange(kind))
              Card(
                child: ListTile(
                  title: Text('${o.student.name} · ${o.student.admissionNumber}'),
                  subtitle: Text(o.reason ?? ''),
                ),
              ),
          ],
      ],
    );
  }
}
