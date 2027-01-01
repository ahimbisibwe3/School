part of 'signed_document.dart';

/// Where a stored result document stands. Wire names match the rules.
enum SignedDocumentStatus {
  draft('draft', 'Draft'),
  awaitingSignature('awaiting_signature', 'Awaiting signature'),
  returned('returned', 'Returned'),
  released('released', 'Released');

  final String wire;
  final String label;
  const SignedDocumentStatus(this.wire, this.label);

  static SignedDocumentStatus fromWire(Object? wire) =>
      SignedDocumentStatus.values.firstWhere(
        (s) => s.wire == wire,
        orElse: () => SignedDocumentStatus.draft,
      );
}

/// How a signature was made. Stored with every signature, so a drawn one can
/// be added later without changing what is already kept. Only `typed` is
/// accepted for now.
enum SignatureType {
  typed('typed'),
  drawn('drawn');

  final String wire;
  const SignatureType(this.wire);

  static SignatureType? fromWire(Object? wire) {
    for (final t in values) {
      if (t.wire == wire) return t;
    }
    return null;
  }
}
