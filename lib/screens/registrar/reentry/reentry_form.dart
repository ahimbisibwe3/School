import 'package:material_ui/material_ui.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../data/models/intake.dart';
import '../../../data/models/student_record.dart';

part 'reentry_form_class.dart';
part 'reentry_form_submit.dart';

/// The re-entry form: the fields and the submit button. The screen owns the
/// state and the loading; this only draws it and reports changes.
class ReentryForm extends StatelessWidget {
  final StudentRecord student;
  final List<Intake> intakes;
  final TextEditingController reason;
  final TextEditingController setController;
  final TextEditingController number;
  final String? intake;
  final int? year;
  final int? semester;

  /// Shown under the class fields; null once the Registrar has chosen a class.
  final String? classNote;
  final String? error;
  final bool busy;
  final void Function(String?) onIntakeChanged;
  final void Function(int?) onYearChanged;
  final void Function(int?) onSemesterChanged;
  final VoidCallback onSubmit;

  const ReentryForm({
    super.key,
    required this.student,
    required this.intakes,
    required this.reason,
    required this.setController,
    required this.number,
    required this.intake,
    required this.year,
    required this.semester,
    required this.classNote,
    required this.error,
    required this.busy,
    required this.onIntakeChanged,
    required this.onYearChanged,
    required this.onSemesterChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final perYear = kTrackDefinitions[student.programType]!.semestersPerYear;
    final semesters = year == null ? 0 : (perYear[year!] ?? 0);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${student.name} · ${student.admissionNumber}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          'Currently ${student.status.label}'
          '${student.setNumber == null ? '' : ', Set ${Intake.formatSet(student.setNumber!)}'}'
          ', Year ${student.year}, Semester ${student.semester}.',
        ),
        const SizedBox(height: 8),
        const Text(
          'Creates a new record and number. Fees and coursework restart; '
          'UHPAB attempts carry over.',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: reason,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'Reason'),
        ),
        DropdownButtonFormField<String>(
          initialValue: intake,
          decoration: const InputDecoration(labelText: 'Intake joined'),
          items: [
            for (final i in intakes)
              DropdownMenuItem(value: i.id, child: Text(i.label)),
          ],
          onChanged: onIntakeChanged,
        ),
        TextField(
          controller: setController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Set',
            helperText: 'A pushback is the next junior set as x.5 (15 to 15.5).',
          ),
        ),
        ..._classFields(context, perYear, semesters),
        ..._numberAndSubmit(context),
      ],
    );
  }
}
