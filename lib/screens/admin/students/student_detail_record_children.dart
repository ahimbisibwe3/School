part of 'student_detail_screen.dart';

extension _StudentDetailRecordChildren on _StudentDetailScreenState {
  List<Widget> _attendanceChildren(BuildContext context) {
    return [
    _heading('Attendance'),
    _section<List<Attendance>>(
      _attendance,
      (items) => [
        if (items.isEmpty)
          const Text('No attendance recorded.')
        else
          AttendanceList(items: items),
      ],
    ),
    ];
  }

  List<Widget> _uhpabChildren(BuildContext context) {
    return [
    _heading('UHPAB results'),
    OutlinedButton.icon(
      onPressed: () => context.push(
        AppRoutes.registrarUhpab,
        extra: _student,
      ),
      icon: const AppIcon(AppIcons.sportsMedal),
      label: const Text('Open UHPAB results'),
    ),
    OutlinedButton.icon(
      onPressed: () => context.push(
        AppRoutes.registrarUhpabSittings,
        extra: _student,
      ),
      icon: const AppIcon(AppIcons.checkBoxWithCheck),
      label: const Text('Open UHPAB sittings and registration'),
    ),
    ];
  }

  List<Widget> _movementChildren(BuildContext context) {
    return [
    _heading('Movement history'),
    OutlinedButton.icon(
      onPressed: () => context.push(
        AppRoutes.registrarStudentHistory,
        extra: _student,
      ),
      icon: const AppIcon(AppIcons.overtime),
      label: const Text('Open movement history'),
    ),
    ];
  }

  List<Widget> _placementChildren(BuildContext context) {
    return [
    _heading('Clinical placements'),
    OutlinedButton.icon(
      onPressed: () => context.push(
        AppRoutes.registrarPlacements,
        extra: _student,
      ),
      icon: const AppIcon(AppIcons.hospital),
      label: const Text('Open clinical placements'),
    ),
    ];
  }

  List<Widget> _disciplineChildren(BuildContext context) {
    return [
    _heading('Discipline'),
    OutlinedButton.icon(
      onPressed: () => context.push(
        AppRoutes.registrarDiscipline,
        extra: _student,
      ),
      icon: const AppIcon(AppIcons.balanceScale),
      label: const Text('Open disciplinary cases'),
    ),
    ];
  }
}
