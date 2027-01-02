import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/student_record.dart';
import '../../../data/repositories/semester_calendar_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../data/models/semester_calendar.dart';
import 'calendar_events_card.dart';
import 'rollover_preview_card.dart';
import 'semester_calendar_card.dart';

/// The Registrar's semester calendar: when this semester and the next start
/// and end (from UHPAB). On the next start date every Active student moves up
/// one semester, without waiting for exams; the preview shows who, and who is
/// held, so holds can be set first.
class SemesterCalendarScreen extends StatefulWidget {
  const SemesterCalendarScreen({super.key});

  @override
  State<SemesterCalendarScreen> createState() => _SemesterCalendarScreenState();
}

class _SemesterCalendarScreenState extends State<SemesterCalendarScreen> {
  final _calendar = SemesterCalendarRepository();
  late final _calendarStream = _calendar.watch();
  late final _students = StudentRepository().watchAllStudents();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Semester calendar')),
      drawer: appDrawer(context, current: 'semester-calendar'),
      body: StreamBuilder<SemesterCalendar>(
        stream: _calendarStream,
        builder: (context, calendarSnap) {
          if (calendarSnap.hasError) {
            return const AppErrorDisplay(
              failure: UnknownFailure('Could not load the semester calendar.'),
            );
          }
          final calendar = calendarSnap.data;
          if (calendar == null) return const AppLoadingIndicator();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SemesterCalendarCard(repository: _calendar, calendar: calendar),
              const SizedBox(height: 16),
              const CalendarEventsCard(),
              const SizedBox(height: 16),
              StreamBuilder<List<StudentRecord>>(
                stream: _students,
                builder: (context, studentSnap) => RolloverPreviewCard(
                  calendar: calendar,
                  students: studentSnap.data,
                  failed: studentSnap.hasError,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
