part of 'student_dashboard_screen.dart';

extension _StudentDashboardTopChildren on _StudentDashboardScreenState {
  /// A student is greeted by first name; a parent or guardian by the name the
  /// Registrar or Bursar saved, or "parent/guardian" if none.
  String _greeting(BuildContext context, StudentRecord student) {
    if (!context.read<StudentProvider>().isGuardian) {
      return 'Hi, ${student.name.split(' ').first}';
    }
    final name = context.read<AuthProvider>().guardianName;
    return 'Hi, ${name.isEmpty ? 'parent/guardian' : name}';
  }

  List<Widget> _appBarActions(BuildContext context, StudentRecord student) {
    return [
      StudentNoticeBell(
        key: ValueKey('notices ${student.admissionNumber}'),
        student: student,
      ),
      IconButton(
        icon: const AppIcon(AppIcons.spiralCalendar),
        tooltip: 'Timetables',
        onPressed: () => context.push(AppRoutes.studentTimetables),
      ),
      IconButton(
        icon: const AppIcon(AppIcons.gear),
        tooltip: 'Settings',
        onPressed: () =>
            context.push(AppRoutes.studentSettings),
      ),
    ];
  }

  List<Widget> _linkChildren(BuildContext context, StudentRecord student) {
    return [
      StudentInfoCard(student: student),

      ListTile(
        leading: const AppIcon(AppIcons.memo, color: AppColors.primary),
        title: const Text('My coursework results'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(AppRoutes.studentResults),
      ),

      ListTile(
        leading: const AppIcon(AppIcons.sportsMedal,
            color: AppColors.primary),
        title: const Text('My UHPAB results'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(AppRoutes.studentUhpab),
      ),

      ListTile(
        leading: const AppIcon(AppIcons.moneyWithWings, color: AppColors.primary),
        title: const Text('My fees'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(AppRoutes.studentFees),
      ),

      AttendanceTile(
        key: ValueKey('attendance ${student.admissionNumber}'),
        admissionNumber: student.admissionNumber,
      ),

      PlacementTile(
        key: ValueKey('placements ${student.admissionNumber}'),
        admissionNumber: student.admissionNumber,
      ),

      DisciplineTile(key: ValueKey(student.admissionNumber), admissionNumber: student.admissionNumber),

      const Divider(height: 1),
    ];
  }
}
