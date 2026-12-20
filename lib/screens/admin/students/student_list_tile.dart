part of 'admin_students_screen.dart';

extension _StudentListTile on _AdminStudentsScreenState {
  Widget _studentTile(
    BuildContext context,
    StudentRecord student, [
    StudentEntry? entry,
  ]) {
    final fee = entry?.currentFeeStatus;
    return ListTile(
      onTap: () => context.push(
        AppRoutes.registrarStudentDetail,
        extra: student,
      ),
      leading: StudentAvatar(
        studentKey: StudentNumber.bioKey(student.studentNumber),
        name: student.name,
      ),
      title: Text(student.name),
      subtitle: Text(
        '${student.studentNumber} · Year ${student.year}, Sem ${student.semester} '
        '· ${_statusLabel(student.status)}'
        '${student.setNumber == null ? '' : ' · Set ${SetKey.numberText(student.setNumber!)}'}'
        '${fee == null ? '' : '\nTuition: ${fee.label}'}',
      ),
      isThreeLine: fee != null,
      trailing: _studentMenu(context, student),
    );
  }

  Widget _studentMenu(BuildContext context, StudentRecord student) {
    return PopupMenuButton<Object>(
      onSelected: (choice) => _onStudentChoice(context, student, choice),
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'bio', child: Text('Bio data')),
        const PopupMenuItem(
          value: 'uhpab',
          child: Text('UHPAB results'),
        ),
        if (StaffAccess.of(context).canPrepareDocuments)
          const PopupMenuItem(
            value: 'documents',
            child: Text('Result slip or transcript'),
          ),
        const PopupMenuItem(
          value: 'placements',
          child: Text('Clinical placements'),
        ),
        const PopupMenuItem(
          value: 'discipline',
          child: Text('Disciplinary cases'),
        ),
        // Only the Registrar sets a student's status.
        if (StaffAccess.of(context).canSetStudentStatus)
          for (final status in StudentStatus.values)
            if (status != student.status)
              PopupMenuItem(
                value: status,
                child: Text(status.action),
              ),
      ],
    );
  }

  void _onStudentChoice(
    BuildContext context,
    StudentRecord student,
    Object choice,
  ) {
    if (choice is StudentStatus) {
      _changeStatus(student, choice);
    } else if (choice == 'discipline') {
      context.push(
        AppRoutes.registrarDiscipline,
        extra: student,
      );
    } else if (choice == 'placements') {
      context.push(
        AppRoutes.registrarPlacements,
        extra: student,
      );
    } else if (choice == 'documents') {
      context.push(
        AppRoutes.registrarDocuments,
        extra: student,
      );
    } else if (choice == 'uhpab') {
      context.push(AppRoutes.registrarUhpab, extra: student);
    } else {
      _openBio(
        StudentNumber.bioKey(student.studentNumber),
        '${student.name} · ${student.studentNumber}',
      );
    }
  }
}
