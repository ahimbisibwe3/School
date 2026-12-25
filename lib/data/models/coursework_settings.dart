/// One part of a subject's coursework, with its own maximum.
class CourseworkComponent {
  final String key;
  final String label;
  final double max;
  const CourseworkComponent(this.key, this.label, this.max);

  factory CourseworkComponent.fromMap(Map data) => CourseworkComponent(
        data['key'] as String,
        data['label'] as String,
        (data['max'] as num).toDouble(),
      );

  Map<String, Object> toMap() => {'key': key, 'label': label, 'max': max};
}

/// A grade and the lowest percentage that earns it.
class GradeBand {
  final String grade;
  final double min;
  const GradeBand(this.grade, this.min);

  factory GradeBand.fromMap(Map data) =>
      GradeBand(data['grade'] as String, (data['min'] as num).toDouble());

  Map<String, Object> toMap() => {'grade': grade, 'min': min};
}

/// What the Registrar sets once and can change later: the pass mark, the
/// grade bands from failure to A+, and the parts a subject is marked in.
class CourseworkSettings {
  /// Percentage of the total needed to pass.
  final double passPercent;

  /// Sorted lowest first; the first band starts at 0.
  final List<GradeBand> bands;

  /// Used by every subject without its own list.
  final List<CourseworkComponent> defaultComponents;

  /// Parts for chosen subjects, by subject id.
  final Map<String, List<CourseworkComponent>> subjectComponents;

  const CourseworkSettings({
    required this.passPercent,
    required this.bands,
    required this.defaultComponents,
    this.subjectComponents = const {},
  });

  static const defaults = CourseworkSettings(
    passPercent: 50,
    bands: [
      GradeBand('F', 0),
      GradeBand('D', 50),
      GradeBand('C', 60),
      GradeBand('B', 70),
      GradeBand('A', 80),
      GradeBand('A+', 90),
    ],
    defaultComponents: [CourseworkComponent('coursework', 'Coursework', 100)],
  );

  factory CourseworkSettings.fromMap(Map<String, dynamic>? data) {
    if (data == null) return defaults;
    List<CourseworkComponent> parts(Object? raw) => [
          if (raw is List)
            for (final p in raw)
              if (p is Map) CourseworkComponent.fromMap(p),
        ];
    final bands = [
      if (data['bands'] is List)
        for (final b in data['bands'] as List)
          if (b is Map) GradeBand.fromMap(b),
    ]..sort((a, b) => a.min.compareTo(b.min));
    final defaultParts = parts(data['defaultComponents']);
    final per = data['subjectComponents'];
    return CourseworkSettings(
      passPercent: (data['passPercent'] as num?)?.toDouble() ??
          defaults.passPercent,
      bands: bands.isEmpty ? defaults.bands : bands,
      defaultComponents:
          defaultParts.isEmpty ? defaults.defaultComponents : defaultParts,
      subjectComponents: {
        if (per is Map)
          for (final e in per.entries)
            if (parts(e.value).isNotEmpty) e.key as String: parts(e.value),
      },
    );
  }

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

  /// Null if [text] may be entered for [part]. Blank means not yet marked.
  static String? errorFor(CourseworkComponent part, String text) {
    final value = text.trim();
    if (value.isEmpty) return null;
    final mark = RegExp(r'^\d{1,3}(\.\d)?$').hasMatch(value)
        ? double.parse(value)
        : null;
    return mark == null || mark > part.max
        ? '0 to ${fmt(part.max)}'
        : null;
  }

  /// A number without a needless decimal point.
  static String fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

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
