import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/repositories/student_repository.dart';
import '../../admin/students/student_detail_screen.dart';

/// Opens the student admitted under [admissionNumber], on the Admission tab.
/// Returns false, with a short message, when the record cannot be found or
/// loaded, so the caller can carry on with what it was showing.
Future<bool> openStudentOf(BuildContext context, String admissionNumber) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  try {
    final student =
        await StudentRepository().findByAdmissionNumber(admissionNumber);
    if (student == null) {
      messenger.showSnackBar(SnackBar(
        content: Text('No student record found for $admissionNumber.'),
      ));
      return false;
    }
    await navigator.push(MaterialPageRoute<void>(
      builder: (_) => StudentDetailScreen(student: student),
    ));
    return true;
  } on AppFailure catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return false;
  }
}
