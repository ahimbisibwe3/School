part of 'admin_students_screen.dart';

extension _AdminStudentsActionsChangeStatus on _AdminStudentsScreenState {
  Future<void> _changeStatus(StudentRecord student, StudentStatus status) async {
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
      if (confirmed != true) return;
    }

    if (!mounted) return;
    final details = await askStatusDetails(context, student, status);
    if (details == null) return;

    try {
      if (MovementEntry.leaving(
            status: status,
            personId: student.personKey,
            studentName: student.name,
            fromNumber: student.studentNumber,
          ) !=
          null) {
        // A transfer out or a termination is written with its history line.
        await StudentReentryRepository().leave(
          student: student,
          status: status,
          transferLetter: details.transferLetter,
        );
      } else {
        await _repository.updateStudentStatus(
          studentId: student.id,
          status: status,
          transferLetter: details.transferLetter,
          leaveReason: details.leaveReason,
          leaveSemesters: details.leaveSemesters,
        );
      }
    } on SentForApproval catch (e) {
      // Queued for the Registrar, not an error.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update status: $e')),
        );
      }
    }
  }
}
