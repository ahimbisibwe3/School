part of 'tutor_tile.dart';

extension TutorTileStatusColor on TutorTile {
  Color _statusColor() {
    switch (tutor.status) {
      case AccountStatus.pending:
        return Colors.blueGrey;
      case AccountStatus.active:
        return Colors.green;
      case AccountStatus.suspended:
        return Colors.orange;
      case AccountStatus.terminated:
        return Colors.red;
    }
  }

  /// Button depends on status (Suspend or Reactivate).
  Widget _buildStatusToggleButton(BuildContext context) {
    if (tutor.status == AccountStatus.suspended) {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.green,
          side: const BorderSide(color: Colors.green),
        ),
        onPressed: () => _setStatus(context, AccountStatus.active),
        child: const Text('Reactivate'),
      );
    }

    return OutlinedButton(
      onPressed: () => _setStatus(context, AccountStatus.suspended),
      child: const Text('Suspend'),
    );
  }

  /// Shows why nothing changed, including "sent for approval".
  Future<void> _setStatus(BuildContext context, AccountStatus status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await tutorProvider.updateTutorStatus(tutorId: tutor.id, status: status);
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _approve(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await tutorProvider.approveTutor(tutor.id);
      messenger.showSnackBar(
        SnackBar(content: Text('${tutor.name} approved.')),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _reject(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Reject ${tutor.name}?'),
        content: const Text(
          'Their registration is removed and they are signed out. '
          'To try again, they must use a different email.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await tutorProvider.rejectTutor(tutor.id);
      messenger.showSnackBar(
        SnackBar(content: Text('${tutor.name} rejected.')),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
