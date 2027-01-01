part of 'account_exit_repository.dart';

extension AccountExitRepositoryHandOver on AccountExitRepository {
  /// Registrar: gives a held file to an active tutor assigned to its subject.
  /// The Registrar's, or an assistant's (it waits for approval while Auto-verify
  /// is off).
  Future<void> handOver(String contentId, String tutorId) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.heldHandOver,
      target: contentId,
      summary: () async =>
          'Hand over ${await recordLabel('content_items/$contentId', field: 'fileName', fallback: 'a held file')} '
          'to ${await recordLabel(_tutorPath(tutorId))}',
      payload: () => {'contentId': contentId, 'tutorId': tutorId},
    );
    await _run(
      () => _content.doc(contentId).update({
        'uploadedByTutorId': tutorId,
        'heldBySchool': false,
        'handedOverAt': FieldValue.serverTimestamp(),
        'handedOverBy': _uid,
      }),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    await ConnectivityGuard.requireOnline();
    try {
      await action();
    } on FirebaseException catch (e) {
      throw StaffManagementFailure(
        e.code == 'permission-denied'
            ? 'You do not have permission to do that.'
            : 'Could not save. Check your connection and try again.',
      );
    }
  }
}
