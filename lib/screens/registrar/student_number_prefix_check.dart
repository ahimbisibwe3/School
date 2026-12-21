import 'package:material_ui/material_ui.dart';
import '../../core/constants/academic_structure.dart';
import '../../core/utils/student_number.dart';
import '../../core/utils/student_number_suggester.dart';
import '../../data/repositories/student_repository.dart';

/// Warns, without blocking, when a typed number does not start like the
/// others in its class. True to carry on.
Future<bool> confirmNumberPrefix(
  BuildContext context,
  StudentRepository repository, {
  required String intake,
  required ProgramType track,
  required String number,
}) async {
  String? usual;
  try {
    usual = StudentNumberSuggester.classPrefix(
      await repository.numbersInClass(intake, track),
    );
  } catch (_) {
    return true;
  }
  if (usual == null ||
      StudentNumber.normalize(number).startsWith(usual) ||
      !context.mounted) {
    return true;
  }
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Different from the others?'),
      content: Text(
        'Other students in this class start with $usual. '
        '${StudentNumber.normalize(number)} does not.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Change it'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Use it anyway'),
        ),
      ],
    ),
  );
  return ok == true;
}
