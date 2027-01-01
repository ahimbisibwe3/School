part of 'timetable_list_screen.dart';

class TimetableListScreen extends StatelessWidget {
  final TimetableListMode mode;

  const TimetableListScreen({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    // Staff get the academic drawer.
    final isStaffView = mode == TimetableListMode.registrar ||
        mode == TimetableListMode.principal;
    return Scaffold(
      appBar: AppBar(
        leading: isStaffView ? const DrawerMenuButton() : null,
        title: Text(modeTitle(mode)),
      ),
      drawer: isStaffView
          ? academicDrawer(context, current: 'timetables')
          : null,
      body: TimetableListBody(mode: mode),
    );
  }
}
