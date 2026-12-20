part of 'trash_repository.dart';

extension TrashRepositoryRestoreFailure on TrashRepository {
  String _restoreFailure(TrashItem item) =>
      item.kind == TrashKind.tutorAssignment
          ? 'Could not restore. The tutor or the subject may be missing; '
              'restore the subject first.'
          : 'Could not restore. Check your connection and permissions.';

  Future<void> _run(Future<void> Function() write, String failure) async {
    await ConnectivityGuard.requireOnline();
    try {
      await write();
    } on FirebaseException {
      throw UnknownFailure(failure);
    }
  }
}
