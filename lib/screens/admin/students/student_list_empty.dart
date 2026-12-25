part of 'admin_students_screen.dart';

extension _StudentListEmpty on _AdminStudentsScreenState {
  Widget _noStudents(List<StudentRecord> all, String query) {
    // A new student may only have a payment code so far.
    final code = StudentFee.normalizeNumber(query);
    if (StudentFee.numberError(code) == null) {
      return ListView(
        children: [
          const ListTile(title: Text('No registered student matches.')),
          ListTile(
            leading: const AppIcon(AppIcons.identificationCard),
            title: Text('Bio data for payment code $code'),
            subtitle: const Text(
              'For a student with no admission number yet',
            ),
            onTap: () => _openBio(code, 'Payment code $code'),
          ),
        ],
      );
    }
    return AppEmptyState(
      icon: Icons.badge_outlined,
      title: all.isEmpty
          ? 'No students registered yet'
          : 'No student matches',
      message: all.isEmpty
          ? (StaffAccess.of(context).canRegisterStudents
              ? 'Tap the add-person icon at the top to register one.'
              : 'Only the Registrar or a Registrar assistant can register '
                  'students.')
          : 'Check the name or admission number.',
    );
  }
}
