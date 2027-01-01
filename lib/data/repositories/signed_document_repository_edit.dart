part of 'signed_document_repository.dart';

extension SignedDocumentRepositoryEdit on SignedDocumentRepository {
  /// New wording. Every signature and the boss's mark are cleared, the editor
  /// is stamped as the preparer, and a document that has a signer goes back
  /// to them.
  Future<void> edit(
    SignedDocument document, {
    required String title,
    required String content,
    required String editorName,
    required String editorPosition,
  }) =>
      _run('Could not save the changes. The document may be released.', () {
        return _col.doc(document.id).update({
          'title': title,
          'content': content,
          'signatures': <Object>[],
          'preparedBy': _preparedStamp(editorName, editorPosition)
              .toWrite({'type': SignatureType.typed.wire}),
          'verifiedBy': null,
          'returnReason': null,
          'status': (document.signerUid == null
                  ? SignedDocumentStatus.draft
                  : SignedDocumentStatus.awaitingSignature)
              .wire,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  /// Adds the caller's own typed signature (Registrar or chosen signer). The
  /// Registrar's signature on a document someone else prepared also stamps
  /// the Registrar's verification mark ([verify]); nobody can sign or verify
  /// in the Registrar's place, and Auto-verify has no part in it.
  Future<void> sign(
    SignedDocument document, {
    required String name,
    required String position,
    bool verify = false,
  }) =>
      _run('Could not sign. Check that the document is waiting for you.', () {
        return _col.doc(document.id).update({
          'signatures': [
            for (final s in document.signatures) s.toKeep(),
            DocumentSignature(uid: _uid, name: name, position: position)
                .toWrite(),
          ],
          if (verify &&
              document.preparedBy != null &&
              document.preparedBy!.uid != _uid)
            'verifiedBy': DocumentStamp.mine(
              uid: _uid,
              name: name,
              position: position,
            ).toWrite({'mark': 'verified'}),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  /// Picks or changes the second signer, who is told by the screen.
  Future<void> setSigner(
    SignedDocument document, {
    required String signerUid,
    required String signerName,
  }) =>
      _run('Could not add the signer. They may have signed already.', () {
        return _col.doc(document.id).update({
          'signerUid': signerUid,
          'signerName': signerName,
          'status': SignedDocumentStatus.awaitingSignature.wire,
          'returnReason': null,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  Future<void> removeSigner(SignedDocument document) =>
      _run('Could not remove the signer. They may have signed already.', () {
        return _col.doc(document.id).update({
          'signerUid': null,
          'signerName': null,
          'status': SignedDocumentStatus.draft.wire,
          'returnReason': null,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
}
