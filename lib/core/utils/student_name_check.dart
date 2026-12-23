/// Finds students named in a text, so a public post by the Nurse cannot say
/// who is ill. A student counts as named when every word of the name is in
/// the text, in any order ("Akello Mary" matches "Mary Akello"). A one-word
/// name never matches by itself: it would catch every common first name.
List<String> studentsNamedIn(String text, Iterable<String> studentNames) {
  final words = _words(text).toSet();
  final found = <String>[];
  for (final name in studentNames) {
    final parts = _words(name);
    if (parts.length >= 2 && parts.every(words.contains) && !found.contains(name)) {
      found.add(name);
    }
  }
  return found;
}

/// An admission number such as ADM-JULY26-CN-001 in a text.
bool mentionsAdmissionNumber(String text) =>
    RegExp(r'adm-[a-z0-9]+-[a-z0-9]+-\d+', caseSensitive: false).hasMatch(text);

List<String> _words(String text) => text
    .toLowerCase()
    .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
    .where((w) => w.isNotEmpty)
    .toList();
