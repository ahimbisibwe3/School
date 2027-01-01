part of 'result_pdf.dart';

/// Section 6: the dates, one sentence for each group of classes that report
/// together.
void _circularReporting(
  _ResultLayout page,
  int number,
  List<CircularClass> blocks,
  Map<String, CircularDates> dates,
) {
  _numbered(page, number, 'Reporting date');
  String key(CircularClass b) {
    final d = dates[b.classKey];
    return d == null || d.reportingDate.isEmpty
        ? ''
        : '${d.reportingDate}|${d.reportingTime}|${d.note.trim()}';
  }

  final groups = _sameBy(blocks, key);
  for (final group in groups) {
    final d = dates[group.first.classKey];
    final who = _who(group, blocks.length);
    if (d == null || d.reportingDate.isEmpty) {
      _para(page, [
        (
          groups.length == 1
              ? 'The reporting date will be announced.'
              : 'The reporting date for $who will be announced.',
          false,
        ),
      ]);
      continue;
    }
    final time = d.reportingTime.isEmpty
        ? ''
        : ' Reporting time shall be before ${_clock(d.reportingTime)}.';
    _para(page, [
      (
        '$who shall report on ${_ordinalDay(d.reportingDate)}.$time'
            '${d.note.trim().isEmpty ? '' : ' ${d.note.trim()}'}',
        false,
      ),
    ]);
  }
}
