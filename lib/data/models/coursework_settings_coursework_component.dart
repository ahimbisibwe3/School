part of 'coursework_settings.dart';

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
