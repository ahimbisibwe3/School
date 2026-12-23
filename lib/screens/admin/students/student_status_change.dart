import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/reentry.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/student_status.dart';
import '../../../data/repositories/student_reentry_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../data/services/graduation_check.dart';
import 'student_status_dialog.dart';

/// Sets [status] on [student] from the student's page. Completing the course
/// comes only from publishing results, and graduating needs the checks in
/// [graduationBlockers]. True when the status was changed.
Future<bool> changeStudentStatus(
  BuildContext context,
  StudentRecord student,
  StudentStatus status,
) async {
  if (status == StudentStatus.graduated) {
    final blockers = await graduationBlockers(student);
    if (!context.mounted) return false;
    if (blockers.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('${student.name} cannot graduate yet'),
          content: Text(blockers.map((b) => '• $b').join('\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return false;
    }
  }
  var changed = false;

    if (status == StudentStatus.courseTerminated) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Terminate course?'),
          content: Text(
            '${student.name} will no longer be able to access their '
            'academic data. You can set them back to active later.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(c).pop(true),
              child: const Text('Terminate'),
            ),
          ],
        ),
      );
      if (confirmed != true) return false;
    }

    if (!context.mounted) return false;
    final details = await askStatusDetails(context, student, status);
    if (details == null) return false;

    try {
      if (MovementEntry.leaving(
            status: status,
            personId: student.personKey,
            studentName: student.name,
            fromNumber: student.admissionNumber,
          ) !=
          null) {
        // A transfer out or a termination is written with its history line.
        await StudentReentryRepository().leave(
          student: student,
          status: status,
          transferLetter: details.transferLetter,
        );
      } else {
        await StudentRepository().updateStudentStatus(
          studentId: student.id,
          status: status,
          transferLetter: details.transferLetter,
          leaveReason: details.leaveReason,
          leaveSemesters: details.leaveSemesters,
        );
      }
      changed = true;
    } on SentForApproval catch (e) {
      // Queued for the Registrar, not an error.
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update status: $e')),
        );
      }
    }
  return changed;
}
