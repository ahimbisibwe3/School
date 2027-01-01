
part 'coursework_settings_coursework_component.dart';

part 'coursework_settings_to_map.dart';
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
}
