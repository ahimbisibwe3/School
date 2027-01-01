part of 'verification_repository.dart';

extension VerificationRepositoryFirestore on VerificationRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _switches =>
      _firestore.collection('settings').doc('autoVerify');

  CollectionReference<Map<String, dynamic>> get _actions =>
      _firestore.collection('pending_actions');

  String get _uid {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  Stream<bool> watchAutoVerify(Senior senior) => _switches
      .snapshots()
      .map((doc) => autoVerifyOn(doc.data(), senior));

  Future<void> setAutoVerify(Senior senior, bool on) => _run(
        () => _switches.set(
          {
            senior.name: on,
            'updatedBy': _uid,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        ),
      );

  /// Waiting proposals for a senior, newest first.
  Stream<List<PendingAction>> watchPending(Senior senior) => _list(
        _actions
            .where('senior', isEqualTo: senior.name)
            .where('status', isEqualTo: PendingStatus.pending.name)
            .orderBy('createdAt', descending: true),
      );

  /// The signed-in assistant's own proposals, newest first.
  Stream<List<PendingAction>> watchMine() => _list(
        _actions
            .where('requestedBy', isEqualTo: _uid)
            .orderBy('createdAt', descending: true)
            .limit(50),
      );

  Stream<List<PendingAction>> _list(Query<Map<String, dynamic>> query) =>
      query.snapshots().map(
            (found) => [
              for (final d in found.docs) PendingAction.fromMap(d.id, d.data()),
            ],
          );

  Future<void> submit({
    required PendingType type,
    required String requesterName,
    required String target,
    required String summary,
    required Map<String, Object?> payload,
  }) async {
    final ref = _actions.doc();
    await _run(
        () => ref.set({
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
        }),
      );
    unawaited(announceApproval('requested', ref.id));
  }
}
