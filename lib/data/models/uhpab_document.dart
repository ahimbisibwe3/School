part of 'uhpab.dart';

/// A result document uploaded to one student.
class UhpabDocument {
  final String id;

  /// The stored file name.
  final String name;
  final String title;
  final bool published;

  const UhpabDocument({
    required this.id,
    required this.name,
    required this.title,
    this.published = false,
  });

  factory UhpabDocument.fromMap(String id, Map data) => UhpabDocument(
        id: id,
        name: data['name'] as String,
        title: data['title'] as String,
        published: data['published'] == true,
      );

  Map<String, Object> toMap() =>
      {'name': name, 'title': title, 'published': published};

  UhpabDocument withPublished(bool value) => UhpabDocument(
        id: id,
        name: name,
        title: title,
        published: value,
      );

  /// [fileName] made safe to use as the last part of a storage path.
  static String safeName(String fileName) {
    final cleaned = fileName.replaceAll(RegExp(r'[/\\\x00-\x1f]'), '_').trim();
    final name = cleaned.isEmpty || cleaned == '.' || cleaned == '..'
        ? 'result'
        : cleaned;
    // Keeps the end, where the extension is.
    return name.length <= 120 ? name : name.substring(name.length - 120);
  }
}
