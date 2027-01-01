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
        admissionKey: AdmissionNumber.bioKey(student.admissionNumber),
        name: student.name,
      ),
      title: Text(student.name),
      subtitle: Text(
        '${student.admissionNumber} · Year ${student.year}, Sem ${student.semester} '
        '· ${_statusLabel(student.status)}'
        '${student.setNumber == null ? '' : ' · Set ${SetKey.numberText(student.setNumber!)}'}'
        '${fee == null ? '' : '\nTuition: ${fee.label}'}',
      ),
      isThreeLine: fee != null,
    );
  }
}
