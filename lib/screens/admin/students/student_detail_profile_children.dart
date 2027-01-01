// ignore_for_file: invalid_use_of_protected_member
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
    if (StaffAccess.of(context).isRegistrarDuty)
      StudentInterviewSection(
        admissionNumber: _student.admissionNumber,
        canSendLink: _canSendLink,
        canReset: _canManageAccount,
      ),
    if (StaffAccess.of(context).isRegistrarDuty)
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _findingApplication ? null : _viewApplication,
          icon: const AppIcon(AppIcons.pageFacingUp),
          label: const Text('View application'),
        ),
      ),
    ];
  }
}
