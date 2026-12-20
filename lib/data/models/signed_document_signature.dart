part of 'signed_document.dart';

/// One signature: the signer's own name and position, their initials, how it
/// was made, and the date. Earlier signatures kept before initials and type
/// were added have neither ([initials] and [type] are null).
class DocumentSignature {
  final String uid;
  final String name;
  final String position;
  final String? initials;
  final SignatureType? type;
  final DateTime? signedAt;

  const DocumentSignature({
    required this.uid,
    required this.name,
    required this.position,
    this.initials,
    this.type,
    this.signedAt,
  });

  factory DocumentSignature.fromMap(Map<String, dynamic> map) =>
      DocumentSignature(
        uid: map['uid'] as String? ?? '',
        name: map['name'] as String? ?? '',
        position: map['position'] as String? ?? '',
        initials: map['initials'] as String?,
        type: SignatureType.fromWire(map['type']),
        signedAt: (map['signedAt'] as Timestamp?)?.toDate(),
      );

  /// The name as printed: with the initials when they were kept.
  String get printedName =>
      (initials ?? '').isEmpty ? name : '$name ($initials)';

  /// Written by the app. A server timestamp cannot sit inside an array, so
  /// the date is the phone's clock; the rules accept it only within a short
  /// window around the server's own time, so it cannot be back-dated.
  Map<String, dynamic> toWrite() => {
        'uid': uid,
        'name': name,
        'position': position,
        'initials': initialsOf(name),
        'type': SignatureType.typed.wire,
        'signedAt': Timestamp.now(),
      };

  /// What an earlier signature looks like when sent back unchanged.
  /// Only the fields it had when it was kept: the rules compare the whole
  /// signature.
  Map<String, dynamic> toKeep() => {
        'uid': uid,
        'name': name,
        'position': position,
        if (initials != null) 'initials': initials,
        if (type != null) 'type': type!.wire,
        'signedAt': signedAt == null ? null : Timestamp.fromDate(signedAt!),
      };
}
