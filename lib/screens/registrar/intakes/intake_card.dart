import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/intake.dart';
import '../../../data/repositories/intake_repository.dart';
import 'intake_dialogs.dart';
import '../../../widgets/common/action_stack.dart';

part 'intake_card_state.dart';

/// One intake: whether admission is open, the set for each series, and the
/// buttons to close or reopen admission, edit the sets, and mark the intake
/// UHPAB-verified (which closes it for good).
class IntakeCard extends StatelessWidget {
  final IntakeRepository repository;
  final Intake intake;

  const IntakeCard({super.key, required this.repository, required this.intake});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(intake.label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(_state),
            const SizedBox(height: 8),
            for (final series in SetSeries.values)
              Text(
                '${series.label}: set '
                '${intake.sets[series] == null ? 'not set' : Intake.formatSet(intake.sets[series]!)}',
              ),
            const SizedBox(height: 8),
            ActionStack(
              children: [
                OutlinedButton(
                  onPressed: () => _editSets(context),
                  child: const Text('Edit sets'),
                ),
                if (!intake.uhpabVerified) ...[
                  OutlinedButton(
                    onPressed: () => _run(
                      context,
                      () => repository.setAdmissionOpen(
                        intake,
                        !intake.admissionOpen,
                      ),
                    ),
                    child: Text(
                      intake.admissionOpen
                          ? 'Close admission'
                          : 'Reopen admission',
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => _verify(context),
                    child: const Text('Mark UHPAB verified'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
