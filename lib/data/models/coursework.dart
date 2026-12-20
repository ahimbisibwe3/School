part 'coursework_entry.dart';

/// One of the five marks that make up a course unit's coursework.
class CourseworkPart {
  final String key;
  final String label;
  final String shortLabel;
  final int max;

  const CourseworkPart(this.key, this.label, this.shortLabel, this.max);
}

/// Coursework weights, summing to [kCourseworkMax]; rules match.
const List<CourseworkPart> kCourseworkParts = [
  CourseworkPart('practical', 'Practicals and projects', 'Practicals', 10),
  CourseworkPart('assignments', 'Exercises and assignments', 'Assignments', 5),
  CourseworkPart('tests', 'Class tests', 'Tests', 5),
  CourseworkPart('clinical', 'Clinical assessment', 'Clinical', 10),
  CourseworkPart('recordBook', 'Clinical record book', 'Record book', 10),
];

const int kCourseworkMax = 40;

/// Half of [kCourseworkMax]. A complete total below this is a retake.
const int kCourseworkPass = 20;

/// The marks entered so far, by [CourseworkPart.key].
class CourseworkMarks {
  final Map<String, double> values;

  const CourseworkMarks([this.values = const {}]);

  factory CourseworkMarks.fromMap(Object? data) {
    final map = data is Map ? data : const {};
    return CourseworkMarks({
      for (final part in kCourseworkParts)
        if (map[part.key] is num) part.key: (map[part.key] as num).toDouble(),
    });
  }

  /// Null if [text] may be entered for [part]. Blank means not yet marked.
  static String? errorFor(CourseworkPart part, String text) {
    final value = text.trim();
    if (value.isEmpty) return null;
    final mark = RegExp(r'^\d{1,2}(\.\d)?$').hasMatch(value)
        ? double.parse(value)
        : null;
    return mark == null || mark > part.max ? '0 to ${part.max}' : null;
  }

  static String format(double mark) => mark == mark.roundToDouble()
      ? mark.toStringAsFixed(0)
      : mark.toStringAsFixed(1);

  bool get isEmpty => values.isEmpty;

  bool get isComplete =>
      kCourseworkParts.every((part) => values.containsKey(part.key));

  /// One decimal, avoiding float drift.
  double get total =>
      (values.values.fold<double>(0, (a, b) => a + b) * 10).round() / 10;

  /// Only once all five marks are in, so an unfinished entry is not flagged.
  bool get isRetake => isComplete && total < kCourseworkPass;

  bool sameAs(CourseworkMarks other) =>
      kCourseworkParts.every((p) => values[p.key] == other.values[p.key]);
}
