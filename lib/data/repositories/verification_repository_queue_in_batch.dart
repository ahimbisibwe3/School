part of 'verification_repository.dart';

extension VerificationRepositoryQueueInBatch on VerificationRepository {
  /// Adds the request to [batch] instead of saving it alone, for a change
  /// that must land in the same commit as the record it proposes (a post).
  String queueInBatch(
    WriteBatch batch, {
    required PendingType type,
    required String requesterName,
    required String target,
    required String summary,
    required Map<String, Object?> payload,
  }) {
    final ref = _actions.doc();
    batch.set(ref, {
      'senior': type.senior.name,
      'type': type.wire,
      'target': target,
      'summary': summary,
      'payload': payload,
      'requestedBy': _uid,
      'requestedByName': requesterName,
      'status': PendingStatus.pending.name,
      'reason': '',
      'createdAt': FieldValue.serverTimestamp(),
      'decidedBy': null,
      'decidedAt': null,
    });
    return ref.id;
  }

  Future<void> decide(
    String id,
    PendingStatus status, [
    String reason = '',
  ]) async {
    await _run(
      () => _actions.doc(id).update({
        'status': status.name,
        'reason': reason.trim(),
        'decidedBy': _uid,
        'decidedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  Future<void> _run(Future<Object?> Function() action) async {
    await ConnectivityGuard.requireOnline();
    try {
      await action();
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
