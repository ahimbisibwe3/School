part of 'student_detail_screen.dart';

extension _StudentDetailProfileChildren on _StudentDetailScreenState {
  Widget _headerRow(BuildContext context, String status) {
    final programme = kTrackDefinitions[_student.programType]?.label ??
        _student.programType.name;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
      children: [
        StudentAvatar(
          admissionKey: _bioKey,
          name: _student.name,
          radius: 26,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _student.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                '${_student.admissionNumber} · $programme · '
                'Y${_student.year} S${_student.semester}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Chip(label: Text(status[0].toUpperCase() + status.substring(1))),
      ],
      ),
    );
  }

  List<Widget> _admissionChildren(BuildContext context, String status) {
    return [
    _row('Admission number', _student.admissionNumber),
    _row(
      'Programme',
      kTrackDefinitions[_student.programType]?.label ??
          _student.programType.name,
    ),
    _row('Class', 'Year ${_student.year}, Semester ${_student.semester}'),
    _row('Status', status[0].toUpperCase() + status.substring(1)),
    _row('Intake', _student.intake ?? ''),
    _row('Set', _currentSet == null ? '' : Intake.formatSet(_currentSet!)),
    _row('HTIN', _currentHtin ?? ''),
    if (StaffAccess.of(context).isRegistrarDuty)
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _editSetAndHtin,
          icon: const AppIcon(AppIcons.pencil),
          label: const Text('Edit set and HTIN'),
        ),
      ),
    _row('Admitted', DateFormat('d MMM y').format(_student.admittedAt)),
    ];
  }

  /// The sign-in controls, now behind the menu in the app bar.
  bool get _canManageAccount => switch (context.read<AuthProvider>().resolvedRole) {
        final role? => role == UserRole.registrar || role.isPrincipalLevel,
        _ => false,
      };

  void _openAccountSheet() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: StudentAccountSection(admissionNumber: _student.admissionNumber),
        ),
      );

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
