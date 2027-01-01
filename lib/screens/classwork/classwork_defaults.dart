/// What a new classwork starts with, from the subject's latest one: the same
/// "marked out of", and the next name when the last ended in a number
/// ("Test 2" then "Test 3"). The tutor may change both.
({String title, String outOf}) nextClassworkDefaults(
  List<Map<String, dynamic>> itemsNewestFirst,
) {
  if (itemsNewestFirst.isEmpty) return (title: '', outOf: '');
  final last = itemsNewestFirst.first;
  final outOf = last['outOf'];
  final name = '${last['title'] ?? ''}'.trimRight();
  final match = RegExp(r'^(.*?)(\d{1,3})$').firstMatch(name);
  return (
    title: match == null
        ? ''
        : '${match.group(1)}${int.parse(match.group(2)!) + 1}',
    outOf: outOf is int && outOf > 0 ? '$outOf' : '',
  );
}
