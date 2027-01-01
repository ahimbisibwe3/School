import 'coursework_settings.dart';

part 'coursework_entry.dart';
part 'coursework_entry_write.dart';

/// The five parts coursework was first marked in. Entries saved before the
/// Registrar's own parts existed carry no part list and use these.
const List<CourseworkComponent> kCourseworkParts = [
  CourseworkComponent('practical', 'Practicals and projects', 10),
  CourseworkComponent('assignments', 'Exercises and assignments', 5),
  CourseworkComponent('tests', 'Class tests', 5),
  CourseworkComponent('clinical', 'Clinical assessment', 10),
  CourseworkComponent('recordBook', 'Clinical record book', 10),
];

/// The pass mark those entries used: half of the 40 marks.
const double kLegacyPassPercent = 50;

/// The marks entered so far, by part key, with the parts they are marked in
/// and the pass mark that applied when they were entered.
class CourseworkMarks {
  final Map<String, double> values;
  final List<CourseworkComponent> parts;
  final double passPercent;

  const CourseworkMarks([
    this.values = const {},
    this.parts = kCourseworkParts,
    this.passPercent = kLegacyPassPercent,
  ]);

  /// Reads marks, keeping only the keys of [parts].
  factory CourseworkMarks.fromMap(
    Object? data, {
    List<CourseworkComponent> parts = kCourseworkParts,
    double passPercent = kLegacyPassPercent,
  }) {
    final map = data is Map ? data : const {};
    return CourseworkMarks(
      {
        for (final part in parts)
          if (map[part.key] is num) part.key: (map[part.key] as num).toDouble(),
      },
      parts,
      passPercent,
    );
  }

  /// The same parts and pass mark with other values.
  CourseworkMarks withValues(Map<String, double> next) =>
      CourseworkMarks(next, parts, passPercent);

  /// Null if [text] may be entered for [part]. Blank means not yet marked.
  static String? errorFor(CourseworkComponent part, String text) =>
      CourseworkSettings.errorFor(part, text);

  static String format(double mark) => mark == mark.roundToDouble()
      ? mark.toStringAsFixed(0)
      : mark.toStringAsFixed(1);

  bool get isEmpty => values.isEmpty;

  bool get isComplete => parts.every((part) => values.containsKey(part.key));

  /// The most the parts can add up to.
  double get max => parts.fold<double>(0, (a, p) => a + p.max);

  /// One decimal, avoiding float drift.
  double get total =>
      (values.values.fold<double>(0, (a, b) => a + b) * 10).round() / 10;

  /// The total as a percentage of [max], one decimal.
  double get percent => max <= 0 ? 0 : (total / max * 1000).round() / 10;

  /// Only once every part is in, so an unfinished entry is not flagged.
  bool get isRetake => isComplete && percent < passPercent;

  bool sameAs(CourseworkMarks other) =>
      parts.every((p) => values[p.key] == other.values[p.key]);
}
