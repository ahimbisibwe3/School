/// The Registrar's "Semester ends on" date (`settings/semester`). The Worker
/// empties Trash after it.
class SemesterEnd {
  /// YYYY-MM-DD, or null when none is set.
  final String? endsOn;

  const SemesterEnd(this.endsOn);

  factory SemesterEnd.fromMap(Map<String, dynamic>? data) =>
      SemesterEnd(data?['endsOn'] as String?);

  /// The date, or null when unset or not a real date.
  DateTime? get date => parse(endsOn);

  /// Days from [today] (date only) to the end; negative once it has passed.
  int? daysLeft(DateTime today) {
    final end = date;
    if (end == null) return null;
    final a = DateTime(today.year, today.month, today.day);
    return end.difference(a).inDays;
  }

  /// YYYY-MM-DD for [d], as the rules require.
  static String format(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Null unless [value] is a real YYYY-MM-DD date.
  static DateTime? parse(String? value) {
    if (value == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      return null;
    }
    final y = int.parse(value.substring(0, 4));
    final m = int.parse(value.substring(5, 7));
    final d = int.parse(value.substring(8, 10));
    final date = DateTime(y, m, d);
    // 2026-02-31 rolls over to March; refuse it.
    return date.year == y && date.month == m && date.day == d ? date : null;
  }
}
