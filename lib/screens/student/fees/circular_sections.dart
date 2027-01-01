import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/circular_plan.dart';
import '../../../data/models/circular_requirement.dart';
import '../../../data/models/circular_view.dart';

/// A heading with its content, spaced the same way for every section.
class CircularSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const CircularSection({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      );
}

/// `2027-03-01` as `1 March 2027`; the text itself if it is not a date.
String circularDay(String iso) {
  final date = DateTime.tryParse(iso);
  return date == null ? iso : DateFormat('d MMMM y').format(date);
}

class CircularFeeTable extends StatelessWidget {
  final CircularView view;

  const CircularFeeTable(this.view, {super.key});

  @override
  Widget build(BuildContext context) {
    final bold = Theme.of(context).textTheme.titleSmall;
    return CircularSection(title: 'School fees', children: [
      for (final line in view.lines)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(child: Text(line.name)),
            Text(formatUgx(line.amount)),
          ]),
        ),
      const Divider(),
      Row(children: [
        Expanded(child: Text('Total', style: bold)),
        Text(formatUgx(view.total), style: bold),
      ]),
    ]);
  }
}

class CircularPlanSection extends StatelessWidget {
  final CircularPlan plan;

  const CircularPlanSection(this.plan, {super.key});

  @override
  Widget build(BuildContext context) =>
      CircularSection(title: 'Payment guidelines', children: [
        Text('Pay at least ${formatUgx(plan.startMinimum)} at the beginning of '
            'the semester, on top of any balance from before.'),
        for (final i in plan.instalments)
          Text('Then ${formatUgx(i.amount)} by ${circularDay(i.due)}.'),
        if (plan.clearBy.isNotEmpty)
          Text('The remaining balance must be cleared ${plan.clearBy}.'),
      ]);
}

class CircularRequirementsSection extends StatelessWidget {
  final List<CircularRequirement> requirements;

  const CircularRequirementsSection(this.requirements, {super.key});

  @override
  Widget build(BuildContext context) =>
      CircularSection(title: 'What to bring', children: [
        for (final r in requirements) Text('• ${r.name}: ${r.quantity}'),
      ]);
}
