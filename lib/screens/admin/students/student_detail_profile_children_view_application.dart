// ignore_for_file: invalid_use_of_protected_member
part of 'student_detail_screen.dart';

extension _StudentDetailProfileChildrenViewApplication on _StudentDetailScreenState {
  /// Opens the application this student was admitted from. The application
  /// list is the one the Applications screen uses; the match is on the number.
  Future<void> _viewApplication() async {
    setState(() => _findingApplication = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final api = AdmissionApi();
    try {
      final number = AdmissionNumber.normalize(_student.admissionNumber);
      AdmissionRecord? found;
      for (final r in await api.applications()) {
        if (r.admittedNumber.isNotEmpty &&
            AdmissionNumber.normalize(r.admittedNumber) == number) {
          found = r;
          break;
        }
      }
      final record = found;
      if (record == null) {
        messenger.showSnackBar(const SnackBar(
          content: Text('No application on file for this student.'),
        ));
      } else {
        await navigator.push(MaterialPageRoute<void>(
          builder: (_) =>
              AdmissionDetailScreen(record: record, openedFromStudent: true),
        ));
      }
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      api.close();
      if (mounted) setState(() => _findingApplication = false);
    }
  }

  /// Sending a first link: the Registrar, Principal level or a Registrar assistant.
  bool get _canSendLink =>
      _canManageAccount || StaffAccess.of(context).isRegistrarDuty;

  /// The sign-in controls (the Account tab).
  bool get _canManageAccount => switch (context.read<AuthProvider>().resolvedRole) {
        final role? => role == UserRole.registrar || role.isPrincipalLevel,
        _ => false,
      };

  List<Widget> _bioChildren(BuildContext context) {
    return [
    _heading('Bio data'),
    _section<Map<String, String>>(
      _bio,
      (bio) => [
        _row('Date of birth', bio['dateOfBirth'] ?? ''),
        _row('Home district', bio['district'] ?? ''),
        _row('Village', bio['village'] ?? ''),
        _row('Primary school', bio['primarySchool'] ?? ''),
        _row('Secondary school', bio['secondarySchool'] ?? ''),
        OutlinedButton.icon(
          onPressed: _editBio,
          icon: const AppIcon(AppIcons.pencil),
          label: const Text('Edit bio data'),
        ),
      ],
    ),
    // Tutors never reach this screen; the rules guard the photo anyway.
    if (StaffAccess.of(context).canSeeStudentBio) ...[
      const SizedBox(height: 12),
      OfficialPhoto(
        key: ValueKey(_bio),
        bioKey: _bioKey,
        name: _student.name,
        // Shown here only; it is changed, with the rest, under Edit bio data.
        canEdit: false,
        pending: null,
        removed: false,
        onChanged: (_) {},
      ),
    ],
    ];
  }
}
