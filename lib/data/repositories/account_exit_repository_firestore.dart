part of 'account_exit_repository.dart';

extension AccountExitRepositoryFirestore on AccountExitRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _staff =>
      _firestore.collection('staff');


  CollectionReference<Map<String, dynamic>> get _content =>
      _firestore.collection('content_items');

  String get _uid {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  Map<String, dynamic> _termination(TerminationReason reason, String note) {
    final text = note.trim();
    return {
      'status': 'terminated',
      'terminatedAt': FieldValue.serverTimestamp(),
      'terminatedBy': _uid,
      'terminationReason': reason.name,
      if (text.isNotEmpty) 'terminationNote': text,
    };
  }

  /// A reinstated person starts fresh: the termination stamp is removed.
  Map<String, dynamic> _reinstatement() => {
        'status': 'active',
        'reinstatedAt': FieldValue.serverTimestamp(),
        'reinstatedBy': _uid,
        'terminatedAt': FieldValue.delete(),
        'terminatedBy': FieldValue.delete(),
        'terminationReason': FieldValue.delete(),
        'terminationNote': FieldValue.delete(),
      };

  /// A tutor is a staff member, so the tutor's record is the staff record.
  ({DocumentReference<Map<String, dynamic>> ref, bool inStaff}) _tutorRecord(
    String tutorId,
  ) =>
      (ref: _staff.doc(tutorId), inStaff: true);

  /// The path of that record, for the label in an approval request.
  String _tutorPath(String tutorId) => 'staff/$tutorId';

  Map<String, dynamic> _staffStamp() => {
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': _uid,
      };

  Future<void> terminateStaff(
    String staffId,
    TerminationReason reason,
    String note,
  ) =>
      _run(
        () => _staff
            .doc(staffId)
            .update({..._termination(reason, note), ..._staffStamp()}),
      );

  Future<void> reinstateStaff(String staffId) => _run(
        () => _staff
            .doc(staffId)
            .update({..._reinstatement(), ..._staffStamp()}),
      );

  Future<void> clearStaff(String staffId) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.staffClear,
      target: staffId,
      summary: () async => 
        'Clear ${await recordLabel('staff/$staffId')} from the Archive',
      payload: () => {'staffId': staffId},
    );
    await _run(() => _staff.doc(staffId).delete());
  }
}
