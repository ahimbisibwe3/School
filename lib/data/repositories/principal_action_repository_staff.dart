part of 'principal_action_repository.dart';

extension PrincipalActionRepositoryStaff on PrincipalActionRepository {
  CollectionReference<Map<String, dynamic>> get _staff =>
      _firestore.collection('staff');

  CollectionReference<Map<String, dynamic>> get _proposals =>
      _firestore.collection('principal_terminations');

  DocumentReference<Map<String, dynamic>> get _roster =>
      _firestore.collection('director_roster').doc('current');

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  Stream<PrincipalTermination?> watchOpen() => _proposals
      .where('state', isEqualTo: 'open')
      .limit(1)
      .snapshots()
      .map((s) => s.docs.isEmpty
          ? null
          : PrincipalTermination.fromMap(s.docs.first.id, s.docs.first.data()));

  Stream<List<String>> watchRoster() => _roster.snapshots().map(
        (d) => List<String>.from(d.data()?['uids'] as List? ?? const []),
      );

  /// Leading Director only: puts every Director on the roster.
  Future<void> syncRoster() => _guard(() async {
        final me = _uid;
        final current = await _roster.get();
        final listed = <String>{
          ...List<String>.from(current.data()?['uids'] as List? ?? const []),
        };
        if (!current.exists) {
          await _roster.set({
            'uids': [me],
          });
          listed.add(me);
        }
        final directors =
            await _staff.where('role', isEqualTo: 'director').get();
        for (final d in directors.docs) {
          // A removed Director must never return to the roster.
          if (listed.contains(d.id) || d.data()['status'] == 'terminated') {
            continue;
          }
          // One at a time: the rules check each.
          await _roster.update({
            'uids': FieldValue.arrayUnion([d.id]),
          });
        }
      });

  /// Returns the id of the new proposal.
  Future<String> propose({
    required String principalUid,
    required String replacementName,
    required String replacementEmail,
    required Termination termination,
  }) =>
      _guard(() async {
        final me = _uid;
        await syncRoster();
        final open = await _proposals.where('state', isEqualTo: 'open').get();
        if (open.docs.isNotEmpty) {
          throw const StaffManagementFailure(
            'A termination is already waiting for approval.',
          );
        }
        final ref = await _proposals.add({
          'principalUid': principalUid,
          'replacementName': replacementName.trim(),
          'replacementEmail': replacementEmail.trim().toLowerCase(),
          'reason': termination.reason.name,
          'note': termination.note,
          'approvals': [me],
          'state': 'open',
          'createdBy': me,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return ref.id;
      });
}
