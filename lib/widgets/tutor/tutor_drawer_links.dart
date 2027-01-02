part of 'tutor_drawer.dart';

extension _TutorDrawerLinks on TutorDrawer {
  List<Widget> _links(
    BuildContext context,
    void Function(VoidCallback) run,
    Widget Function(IconData, String, VoidCallback, {bool selected}) row,
  ) {
    return [
      row(
        Icons.menu_book_outlined,
        'My subjects',
        () {
          if (current != TutorDrawerPage.subjects) {
            context.go(AppRoutes.tutorDashboard);
          }
        },
        selected: current == TutorDrawerPage.subjects,
      ),
      row(
        Icons.calendar_month_outlined,
        'Timetables',
        () => context.push(AppRoutes.tutorTimetables),
      ),
      row(
        Icons.campaign_outlined,
        'Public Space',
        () => context.push(AppRoutes.publicHome),
      ),
      row(
        Icons.report_outlined,
        'Discipline reports',
        () => context.push(AppRoutes.myReports),
      ),
      row(
        Icons.lightbulb_outline,
        'Suggestion box',
        () => context.push(AppRoutes.suggestionBox),
      ),
      row(
        Icons.person_outline,
        'Profile',
        () => context.push(AppRoutes.tutorProfile),
      ),
      row(
        Icons.alarm,
        'Reminders',
        () => Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(builder: (_) => const RemindersScreen()),
        ),
      ),
      NoticesDrawerTile(onAct: run),
    ];
  }
}
