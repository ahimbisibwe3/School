import 'package:material_ui/material_ui.dart';

import '../../../data/models/circular_semester_dates.dart';
import '../../../data/models/intake.dart';
import '../../../data/repositories/semester_calendar_repository.dart';

part 'intake_dialogs_intake_label_dialog_state.dart';

/// Asks for a new intake's label (e.g. JULY26); null if cancelled. Returns the
/// label as stored (see [Intake.normalizeLabel]).
Future<String?> askIntakeLabel(BuildContext context) => showDialog<String>(
      context: context,
      builder: (_) => const _IntakeLabelDialog(),
    );

class _IntakeLabelDialog extends StatefulWidget {
  const _IntakeLabelDialog();

  @override
  State<_IntakeLabelDialog> createState() => _IntakeLabelDialogState();
}

/// Asks for this intake's set in each series (blank = none yet); null if
/// cancelled.
Future<Map<SetSeries, num>?> askIntakeSets(
  BuildContext context,
  Intake intake,
) =>
    showDialog<Map<SetSeries, num>>(
      context: context,
      builder: (_) => _IntakeSetsDialog(intake: intake),
    );

class _IntakeSetsDialog extends StatefulWidget {
  final Intake intake;
  const _IntakeSetsDialog({required this.intake});

  @override
  State<_IntakeSetsDialog> createState() => _IntakeSetsDialogState();
}

class _IntakeSetsDialogState extends State<_IntakeSetsDialog> {
  late final Map<SetSeries, TextEditingController> _controllers = {
    for (final series in SetSeries.values)
      series: TextEditingController(
        text: widget.intake.sets[series] == null
            ? ''
            : Intake.formatSet(widget.intake.sets[series]!),
      ),
  };
  String? _error;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final sets = <SetSeries, num>{};
    for (final entry in _controllers.entries) {
      final text = entry.value.text.trim();
      if (text.isEmpty) continue;
      final value = num.tryParse(text);
      if (value == null || value < 1 || value > 999) {
        setState(() => _error = 'Each set is a number from 1 to 999.');
        return;
      }
      sets[entry.key] = value;
    }
    Navigator.of(context).pop(sets);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Sets for ${widget.intake.label}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final series in SetSeries.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: _controllers[series],
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: series.label),
                ),
              ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
