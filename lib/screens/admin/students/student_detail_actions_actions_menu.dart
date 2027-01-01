part of 'student_detail_screen.dart';

extension _StudentDetailActionsActionsMenu on _StudentDetailScreenState {
  Widget _actionsMenu(BuildContext context) {
    final canSetStatus = StaffAccess.of(context).canSetStudentStatus;
    if (!canSetStatus) return const SizedBox.shrink();
    // Only the Registrar sends a student home; an assistant cannot.
    final isRegistrar =
        context.read<AuthProvider>().resolvedRole == UserRole.registrar;
    final active = _student.status == StudentStatus.active;
    return PopupMenuButton<Object>(
      tooltip: 'More',
      onSelected: (choice) async {
        if (choice == 'suspend') {
          await _suspend();
        } else if (choice == 'endSuspension') {
          await _endSuspension();
        } else if (choice is StudentStatus) {
          final changed = await changeStudentStatus(context, _student, choice);
          if (changed && context.mounted) Navigator.of(context).pop();
        }
      },
      itemBuilder: (_) => [
        if (isRegistrar && active && _student.suspension == null)
          const PopupMenuItem(value: 'suspend', child: Text('Send home (suspend)')),
        if (isRegistrar && _student.suspension != null)
          const PopupMenuItem(
              value: 'endSuspension', child: Text('End suspension')),
        for (final status in _manualStatuses)
          PopupMenuItem(value: status, child: Text(status.action)),
      ],
    );
  }
}
