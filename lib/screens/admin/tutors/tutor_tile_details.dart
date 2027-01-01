// ignore_for_file: invalid_use_of_protected_member

part of 'tutor_tile.dart';

extension _TutorTileDetails on TutorTile {
  List<Widget> _detailRows(BuildContext context, StaffAccess access) {
    return [
      // Tutors are assigned under Structure, beside each subject.
      if (access.canAssignTutors)
        TutorAssignmentList(tutorId: tutor.id, tutorProvider: tutorProvider),
      if (access.canAssignTutors && access.canSuspendTutors)
        const SizedBox(height: 8),
      if (access.canSuspendTutors)
        Row(children: [Expanded(child: _buildStatusToggleButton(context))]),
      // Lost phone or code: the Principal or Deputy hands over a new one.
      if (tutor.status == AccountStatus.active &&
          access.canIssueTutorCodes) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.password),
          label: const Text('New access code'),
          onPressed: () =>
              issueAccessCodeFor(context, uid: tutor.id, name: tutor.name),
        ),
      ],
    ];
  }
}
