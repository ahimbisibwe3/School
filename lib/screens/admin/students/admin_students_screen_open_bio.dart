part of 'admin_students_screen.dart';

extension _AdminStudentsScreenStateOpenBio on _AdminStudentsScreenState {
  void _openBio(String bioKey, String label) => context.push(
        AppRoutes.registrarStudentBio,
        extra: (bioKey: bioKey, label: label),
      );

  String _statusLabel(StudentStatus status) => status.label;
}
