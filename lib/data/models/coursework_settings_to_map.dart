part of 'coursework_settings.dart';

extension CourseworkSettingsToMap on CourseworkSettings {
  Map<String, Object> toMap() => {
        'passPercent': passPercent,
        'bands': [for (final b in bands) b.toMap()],
        'defaultComponents': [for (final c in defaultComponents) c.toMap()],
        'subjectComponents': {
          for (final e in subjectComponents.entries)
            e.key: [for (final c in e.value) c.toMap()],
        },
      };

  List<CourseworkComponent> componentsFor(String subjectId) =>
      subjectComponents[subjectId] ?? defaultComponents;

  /// The total as a percentage of the maximum, one decimal.
  double percentOf(Map<String, double> marks, String subjectId) {
    final parts = componentsFor(subjectId);
    final max = parts.fold<double>(0, (a, c) => a + c.max);
    if (max <= 0) return 0;
    final total = parts.fold<double>(0, (a, c) => a + (marks[c.key] ?? 0));
    return (total / max * 1000).round() / 10;
  }

  /// Marked in every part of the subject.
  bool isComplete(Map<String, double> marks, String subjectId) =>
      componentsFor(subjectId).every((c) => marks.containsKey(c.key));

  /// The highest band reached; null until every part is marked.
  String? gradeFor(Map<String, double> marks, String subjectId) {
    if (!isComplete(marks, subjectId)) return null;
    return gradeForPercent(percentOf(marks, subjectId));
  }

  /// The highest band a percentage reaches.
  String gradeForPercent(double p) {
    var grade = bands.first.grade;
    for (final b in bands) {
      if (p >= b.min) grade = b.grade;
    }
    return grade;
  }

  /// A retake only once every part is marked.
  bool isRetake(Map<String, double> marks, String subjectId) =>
      isComplete(marks, subjectId) &&
      percentOf(marks, subjectId) < passPercent;

  /// Null if the settings may be saved.
  String? validate() {
    if (passPercent <= 0 || passPercent > 100) {
      return 'The pass mark must be between 1 and 100.';
    }
    if (bands.isEmpty || bands.first.min != 0) {
      return 'The lowest grade must start at 0.';
    }
    for (var i = 1; i < bands.length; i++) {
      if (bands[i].min <= bands[i - 1].min) {
        return 'Each grade must start higher than the one below it.';
      }
    }
    if (bands.any((b) => b.grade.trim().isEmpty || b.min > 100)) {
      return 'Every grade needs a name and a start from 0 to 100.';
    }
    bool bad(List<CourseworkComponent> l) =>
        l.isEmpty ||
        l.length > 10 ||
        l.any((c) => c.max <= 0 || c.max > 100 || c.label.trim().isEmpty) ||
        l.map((c) => c.key).toSet().length != l.length;
    if (bad(defaultComponents) || subjectComponents.values.any(bad)) {
      return 'Each subject needs 1 to 10 parts with different names and a '
          'maximum up to 100.';
    }
    return null;
  }
}
