part of 'signed_document_repository.dart';

extension SignedDocumentRepositoryReturnIt on SignedDocumentRepository {
  /// The signer sends it back with a reason.
  Future<void> returnIt(SignedDocument document, String reason) =>
      _run('Could not return the document. Give a short reason.', () {
        return _col.doc(document.id).update({
          'status': SignedDocumentStatus.returned.wire,
          'returnReason': reason.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  /// Only when everyone chosen has signed; the rules check it too.
  Future<void> release(SignedDocument document) =>
      _run('Could not release. Every chosen signer must sign first.', () {
        return _col.doc(document.id).update({
          'status': SignedDocumentStatus.released.wire,
          'releasedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  Future<void> delete(SignedDocument document) =>
      _run('Could not delete. A released document stays.', () {
        return _col.doc(document.id).delete();
      });
}
