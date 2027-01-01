/// The initials printed beside a typed name: the first letter of each word,
/// upper case, at most five ("Mary Ann Okello" gives "MAO"). A word that does
/// not start with a letter ("(Dr.)", "-") adds nothing.
String initialsOf(String name) {
  final letter = RegExp(r'\p{L}', unicode: true);
  final out = StringBuffer();
  var count = 0;
  for (final word in name.trim().split(RegExp(r'\s+'))) {
    if (word.isEmpty || count == 5) continue;
    final first = String.fromCharCode(word.runes.first);
    if (!letter.hasMatch(first)) continue;
    out.write(first.toUpperCase());
    count++;
  }
  return out.toString();
}
