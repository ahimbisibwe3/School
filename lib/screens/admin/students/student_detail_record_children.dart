part of 'student_detail_screen.dart';

extension _StudentDetailRecordChildren on _StudentDetailScreenState {
  List<Widget> _recordChildren(BuildContext context) {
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
    _heading('UHPAB results'),
    OutlinedButton.icon(
      onPressed: () => context.push(
        AppRoutes.registrarUhpab,
        extra: _student,
      ),
      icon: const Icon(Icons.workspace_premium),
      label: const Text('Open UHPAB results'),
    ),
    OutlinedButton.icon(
      onPressed: () => context.push(
        AppRoutes.registrarUhpabSittings,
        extra: _student,
      ),
      icon: const Icon(Icons.fact_check),
      label: const Text('Open UHPAB sittings and registration'),
    ),
    _heading('Movement history'),
    OutlinedButton.icon(
      onPressed: () => context.push(
        AppRoutes.registrarStudentHistory,
        extra: _student,
      ),
      icon: const Icon(Icons.history),
      label: const Text('Open movement history'),
    ),
    _heading('Clinical placements'),
    OutlinedButton.icon(
      onPressed: () => context.push(
        AppRoutes.registrarPlacements,
        extra: _student,
      ),
      icon: const Icon(Icons.local_hospital),
      label: const Text('Open clinical placements'),
    ),
    _heading('Discipline'),
    OutlinedButton.icon(
      onPressed: () => context.push(
        AppRoutes.registrarDiscipline,
        extra: _student,
      ),
      icon: const Icon(Icons.gavel),
      label: const Text('Open disciplinary cases'),
    ),
    ];
  }
}
