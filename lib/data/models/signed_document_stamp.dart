part of 'signed_document.dart';

/// Who stands behind a document: [PreparedBy] wrote it (typed name, position,
/// initials, the date); the boss's verification mark is the same stamp with
/// `mark` set.
class DocumentStamp {
  final String uid;
  final String name;
  final String position;
  final String initials;
  final DateTime? at;

  const DocumentStamp({
    required this.uid,
    required this.name,
    required this.position,
    required this.initials,
    this.at,
  });

  /// The caller's own stamp, as the repository writes it. The date is the
  /// server's (a stamp sits in a map, not an array, so that is allowed).
  factory DocumentStamp.mine({
    required String uid,
    required String name,
    required String position,
  }) =>
      DocumentStamp(
        uid: uid,
        name: name,
        position: position,
        initials: initialsOf(name),
      );

  static DocumentStamp? fromMap(Object? raw) {
    if (raw is! Map) return null;
    return DocumentStamp(
      uid: raw['uid'] as String? ?? '',
      name: raw['name'] as String? ?? '',
      position: raw['position'] as String? ?? '',
      initials: raw['initials'] as String? ?? '',
      at: (raw['at'] as Timestamp?)?.toDate(),
    );
  }

  /// `{type: typed}` for a preparer's typed signature, `{mark: verified}` for
  /// a boss's verification mark.
  Map<String, dynamic> toWrite(Map<String, String> extra) => {
        'uid': uid,
        'name': name,
        'position': position,
        'initials': initials,
        ...extra,
        'at': FieldValue.serverTimestamp(),
      };

  /// `Mary Ann Okello (MAO), Deputy Registrar, 8 Dec 2026` for printing.
  String line() {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final date = at;
    return '$name ($initials), $position'
        '${date == null ? '' : ', ${date.day} ${months[date.month - 1]} ${date.year}'}';
  }
}
