part of 'tutor_tile.dart';

extension TutorTileStatusColor on TutorTile {
  Color _statusColor() {
    switch (tutor.status) {
      case AccountStatus.pending:
        return Colors.blueGrey; // not used: a tutor applies as staff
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
}
