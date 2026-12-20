// ignore_for_file: invalid_use_of_protected_member

part of 'tutor_tile.dart';

extension _TutorTileDetails on TutorTile {
  List<Widget> _detailRows(BuildContext context, StaffAccess access) {
    return [
      // A new registration waits for approval; nothing else applies.
      if (tutor.isPending && tutor.phone.isNotEmpty) ...[
        Text('Phone: ${tutor.phone}'),
        const SizedBox(height: 8),
      ],
      if (tutor.isPending)
        if (access.canApproveTutors)
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => _approve(context),
                  child: const Text('Approve'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                  onPressed: () => _reject(context),
                  child: const Text('Reject'),
                ),
              ),
            ],
          )
        else
          const Text(
            'Waiting for the Principal or Deputy Principal to approve.',
          )
      // Assigning tutors to subjects is academic: the Registrar's.
      else if (access.canAssignTutors)
        OutlinedButton.icon(
          icon: const Icon(Icons.add_link),
          label: const Text('Assign to Subject'),
          onPressed: () => _showAssignDialog(context),
        ),
      if (!tutor.isPending && access.canAssignTutors)
        TutorAssignmentList(tutorId: tutor.id, tutorProvider: tutorProvider),
      if (!tutor.isPending && access.canAssignTutors && access.canSuspendTutors)
        const SizedBox(height: 8),
      if (!tutor.isPending && access.canSuspendTutors)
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
