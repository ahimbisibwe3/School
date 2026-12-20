part of 'leadership_repository.dart';

extension LeadershipRepositoryStaff on LeadershipRepository {
  CollectionReference<Map<String, dynamic>> get _staff =>
      _firestore.collection('staff');

  CollectionReference<Map<String, dynamic>> get _proposals =>
      _firestore.collection('leader_replacements');

  DocumentReference<Map<String, dynamic>> get _roster =>
      _firestore.collection('director_roster').doc('current');

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  Map<String, dynamic> _stamp(Map<String, dynamic> changes) => {
        ...changes,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': _uid,
      };

  Stream<List<LeaderReplacement>> watchOpenReplacements() => _proposals
      .where('state', isEqualTo: 'open')
      .snapshots()
      .map((s) => [
            for (final d in s.docs) LeaderReplacement.fromMap(d.id, d.data()),
          ]);

  /// The Leading Director passes "leading" to another Director.
  Future<void> handOver(String toUid) => _guard(() async {
        final batch = _firestore.batch()
          ..update(
            _staff.doc(_uid),
            _stamp({'leading': false, 'handedTo': toUid}),
          )
          ..update(_staff.doc(toUid), _stamp({'leading': true}));
        await batch.commit();
      });

  /// The Leading Director removes another Director.
  Future<void> removeDirector(String uid, Termination termination) =>
      _guard(() async {
        // The rules need the Director on the roster to take them off it.
        await PrincipalActionRepository(firestore: _firestore, auth: _auth)
            .syncRoster();
        final batch = _firestore.batch()
          ..update(
            _staff.doc(uid),
            _stamp({
              'status': 'terminated',
              'terminatedAt': FieldValue.serverTimestamp(),
              'terminatedBy': _uid,
              'terminationReason': termination.reason.name,
              if (termination.note.isNotEmpty)
                'terminationNote': termination.note,
            }),
          )
          ..update(_roster, {
            'uids': FieldValue.arrayRemove([uid]),
          });
        await batch.commit();
      });

  /// The Leading Director brings a removed Director back.
  Future<void> reinstateDirector(String uid) => _guard(() async {
        // Creates the roster if this is somehow the first change to it.
        await PrincipalActionRepository(firestore: _firestore, auth: _auth)
            .syncRoster();
        final batch = _firestore.batch()
          ..update(
            _staff.doc(uid),
            _stamp({
              'status': 'active',
              'reinstatedAt': FieldValue.serverTimestamp(),
              'reinstatedBy': _uid,
              'terminatedAt': FieldValue.delete(),
              'terminatedBy': FieldValue.delete(),
              'terminationReason': FieldValue.delete(),
              'terminationNote': FieldValue.delete(),
            }),
          )
          ..update(_roster, {
            'uids': FieldValue.arrayUnion([uid]),
          });
        await batch.commit();
      });
}
