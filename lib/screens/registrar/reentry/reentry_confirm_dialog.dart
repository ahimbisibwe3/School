import 'package:material_ui/material_ui.dart';

import '../../../data/models/intake.dart';
import '../../../data/models/student_record.dart';

/// Asks the Registrar to confirm a re-entry: what the student gets, what
/// starts fresh, and that it cannot be undone. True if they confirm.
Future<bool?> confirmReentry(
  BuildContext context, {
  required StudentRecord student,
  required String number,
  required num set,
  required int year,
  required int semester,
}) =>
    showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Re-enter ${student.name}?'),
        content: Text(
          'New number $number, ${Intake.formatSet(set)}, Year $year, '
          'Semester $semester.\n'
          'Fees and coursework restart; UHPAB attempts carry over. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Re-enter student'),
          ),
        ],
      ),
    );
