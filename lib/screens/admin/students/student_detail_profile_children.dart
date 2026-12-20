part of 'student_detail_screen.dart';

extension _StudentDetailProfileChildren on _StudentDetailScreenState {
  List<Widget> _identityChildren(BuildContext context, String status) {
    return [
    Row(
      children: [
        StudentAvatar(
          studentKey: _bioKey,
          name: _student.name,
          radius: 36,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            _student.name,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
      ],
    ),
    _heading('Admission'),
    _row('Student number', _student.studentNumber),
    _row(
      'Programme',
      kTrackDefinitions[_student.programType]?.label ??
          _student.programType.name,
    ),
    _row('Class', 'Year ${_student.year}, Semester ${_student.semester}'),
    _row('Status', status[0].toUpperCase() + status.substring(1)),
    _row('Intake', _student.intake ?? ''),
    _row('Set', _currentSet == null ? '' : Intake.formatSet(_currentSet!)),
    _row('UHPAB NSIN', _currentNsin ?? ''),
    if (StaffAccess.of(context).isRegistrarDuty)
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _editSetAndNsin,
          icon: const Icon(Icons.edit),
          label: const Text('Edit set and UHPAB NSIN'),
        ),
      ),
    _row('Admitted', DateFormat('d MMM y').format(_student.admittedAt)),
    if (context.read<AuthProvider>().resolvedRole
        case final role?
        when role == UserRole.registrar || role.isPrincipalLevel) ...[
      _heading('Student account'),
      StudentAccountSection(studentNumber: _student.studentNumber),
    ],
    ];
  }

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
          icon: const Icon(Icons.edit),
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
        canEdit: StaffAccess.of(context).canEditStudentBio,
      ),
    ],
    ];
  }
}
