part of 'signed_document_repository.dart';

extension SignedDocumentRepositoryCol on SignedDocumentRepository {
  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('signed_documents');

  String get _uid {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  List<SignedDocument> _docs(QuerySnapshot<Map<String, dynamic>> snap) => [
        for (final d in snap.docs) SignedDocument.fromMap(d.id, d.data()),
      ]..sort((a, b) => (b.updatedAt ?? DateTime(0))
          .compareTo(a.updatedAt ?? DateTime(0)));

  /// Everything the Registrar side may see.
  Stream<List<SignedDocument>> watchAll() => _col.snapshots().map(_docs);

  /// Documents waiting for this signer.
  Stream<List<SignedDocument>> watchForSigner() => _col
      .where('signerUid', isEqualTo: _uid)
      .snapshots()
      .map(_docs);

  /// Documents the Registrar has released.
  Stream<List<SignedDocument>> watchReleased() => _col
      .where('status', isEqualTo: SignedDocumentStatus.released.wire)
      .snapshots()
      .map(_docs);

  Stream<SignedDocument?> watch(String id) => _col.doc(id).snapshots().map(
        (s) => s.exists ? SignedDocument.fromMap(s.id, s.data()!) : null,
      );

  Future<T> _run<T>(String failure, Future<T> Function() action) async {
    await ConnectivityGuard.requireOnline();
    try {
      return await action();
    } on FirebaseException {
      throw CourseworkFailure(failure);
    }
  }

  DocumentStamp _preparedStamp(String name, String position) =>
      DocumentStamp.mine(uid: _uid, name: name, position: position);

  /// Saves a new draft; returns its id. The preparer's typed name, position
  /// and initials are stamped on it.
  Future<String> create({
    required String kind,
    required String admissionNumber,
    required String studentName,
    required String title,
    required String content,
    required String createdByName,
    required String createdByPosition,
  }) =>
      _run('Could not save the document. Try again.', () async {
        final ref = await _col.add({
          'kind': kind,
          'admissionNumber': admissionNumber,
          'studentName': studentName,
          'title': title,
          'content': content,
          'status': SignedDocumentStatus.draft.wire,
          'createdBy': _uid,
          'createdByName': createdByName,
          'signerUid': null,
          'signerName': null,
          'signatures': <Object>[],
          'preparedBy': _preparedStamp(createdByName, createdByPosition)
              .toWrite({'type': SignatureType.typed.wire}),
          'returnReason': null,
          'releasedAt': null,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return ref.id;
      });
}
