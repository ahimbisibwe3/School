import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../data/models/student_status.dart';
import '../../../providers/student_provider.dart';
import '../../../widgets/common/app_error_display.dart';

part 'student_account_inactive_screen_body.dart';

/// Inactive student; can still sign out.
class StudentAccountInactiveScreen extends StatelessWidget {
  const StudentAccountInactiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final student = context.watch<StudentProvider>().currentStudent;

    if (student == null) {
      return Scaffold(
        body: const AppErrorDisplay(
          failure: UnknownFailure('No student session found.'),
        ),
      );
    }

    // A record that a re-entry replaced still finds the student, and says
    // which number to use now.
    final moved = student.movedTo;
    final (title, message) = switch (student.status) {
      StudentStatus.archived when moved != null => (
          'New Admission Number',
          'You now have a new admission number: $moved. Ask the Registrar to '
              'link it to your account.',
        ),
      StudentStatus.archived when student.archivedFrom == 'courseTerminated' => (
          'Course Terminated',
          'Your enrolment has been terminated. Contact the Registrar if '
          'this is a mistake.',
        ),
      StudentStatus.courseTerminated => (
          'Course Terminated',
          'Your enrolment has been terminated. Contact the Registrar if '
          'this is a mistake.',
        ),
      StudentStatus.graduated => (
          'Graduated',
          'You have completed your course. Contact the Registrar if you '
              'need your records.',
        ),
      StudentStatus.onLeave => (
          'On Leave',
          'You are on leave from your course. Contact the Registrar about '
              'returning.',
        ),
      StudentStatus.completedCourse => (
          'Course Completed',
          'You have completed your course. Contact the Registrar if you '
              'need your records.',
        ),
      StudentStatus.transferredOut => (
          'Transferred Out',
          'You have transferred out of the school. Contact the Registrar '
              'if you need your records.',
        ),
      StudentStatus.archived => (
          'Account Archived',
          'Your record has been archived. Contact the Registrar for '
              'more information.',
        ),
      _ => (
          'Account Suspended',
          'Your account has been suspended. Contact the Registrar for '
              'more information.',
        ),
    };

    return _body(context, title, message);
  }
}
