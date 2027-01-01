/// A picture or file the Bursar uploaded as the circular, such as one typed in
/// Word. [key] is where it sits in the private bucket.
class IssuedFile {
  final String name;
  final String key;
  final String contentType;
  final int size;

  const IssuedFile({
    required this.name,
    required this.key,
    required this.contentType,
    required this.size,
  });

  /// What the bucket accepts for a circular (same as the Worker's list).
  static const extensions = ['jpg', 'jpeg', 'png', 'heic', 'pdf', 'doc', 'docx'];
  static const contentTypes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'heic': 'image/heic',
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx': 'application/vnd.openxmlformats-officedocument.'
        'wordprocessingml.document',
  };
  static const maxBytes = 95 * 1024 * 1024;

  static String keyFor(String semester, String paymentNumber, String name) =>
      'circulars/$semester/$paymentNumber/$name';

  factory IssuedFile.fromMap(Map<String, dynamic> m) => IssuedFile(
        name: m['name'] as String? ?? '',
        key: m['key'] as String? ?? '',
        contentType: m['contentType'] as String? ?? '',
        size: (m['size'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() =>
      {'name': name, 'key': key, 'contentType': contentType, 'size': size};

  bool get isImage => const ['image/jpeg', 'image/png', 'image/heic']
      .contains(contentType);
}

/// One logged correction: what the circular said before, and why it changed.
class CircularCorrection {
  final String at; // ISO time, UTC
  final String by; // uid
  final String reason;
  final Map<String, dynamic> previous;

  const CircularCorrection({
    required this.at,
    required this.by,
    required this.reason,
    required this.previous,
  });

  factory CircularCorrection.fromMap(Map<String, dynamic> m) =>
      CircularCorrection(
        at: m['at'] as String? ?? '',
        by: m['by'] as String? ?? '',
        reason: m['reason'] as String? ?? '',
        previous: Map<String, dynamic>.from(m['previous'] as Map? ?? const {}),
      );

  Map<String, dynamic> toMap() =>
      {'at': at, 'by': by, 'reason': reason, 'previous': previous};
}
