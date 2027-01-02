import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/student_provider.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/attendance/attendance_tile.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/discipline/discipline_tile.dart';
import '../../../widgets/placement/placement_tile.dart';
import '../../../data/models/student_record.dart';
import 'guardian_notice.dart';
import 'student_info_card.dart';
import 'suspension_notice.dart';
import 'student_notice_bell.dart';
import 'suggestion_box_tile.dart';
import 'student_subject_tile.dart';
import '../../../widgets/common/overflow_menu.dart';
import '../../../widgets/common/next_up_card.dart';
import '../../../widgets/common/reminders_card.dart';
import '../../reminders/reminders_screen.dart';

part 'student_dashboard_screen_top_children.dart';
part 'student_dashboard_screen_subject_children.dart';

/// Student home: details and their class's subjects (live).
class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() =>
      _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final student = context.watch<StudentProvider>().currentStudent;

    if (student == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Student Dashboard')),
        body: const AppErrorDisplay(
          failure: UnknownFailure(
            'No active student session. Please enter your admission number to '
            'continue.',
          ),
        ),
      );
    }

    return Scaffold(
      // A parent or guardian only reads, so has no reminders.
      drawer: context.read<StudentProvider>().isGuardian
          ? null
          : Drawer(
              child: SafeArea(
                child: ListView(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.alarm),
                      title: const Text('Reminders'),
                      onTap: () {
                        final navigator = Navigator.of(context);
                        navigator.pop();
                        RemindersScreen.open(navigator.context);
                      },
                    ),
                  ],
                ),
              ),
            ),
      appBar: AppBar(
        title: Text(_greeting(context, student)),
        actions: _appBarActions(context, student),
      ),
      // Scroll the whole page for small phones.
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (context.read<StudentProvider>().isGuardian)
              GuardianNotice(studentName: student.name),
            if (student.suspension != null &&
                student.suspension!.isCurrent(DateTime.now()))
              SuspensionNotice(suspension: student.suspension!),
            if (!context.read<StudentProvider>().isGuardian)
              const RemindersCard(),
            NextUpCard.student(
              student,
              key: ValueKey('next ${student.admissionNumber}'),
            ),
            const SuggestionBoxTile(),
            ..._linkChildren(context, student),
            ..._subjectChildren(context, student),
          ],
        ),
      ),
    );
  }
}
