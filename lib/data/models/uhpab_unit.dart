part of 'uhpab.dart';

/// A typed UHPAB mark for one course unit.
class UhpabUnit {
  final String subjectId;
  final String subjectName;
  final int year;
  final int semester;
  final double mark;
  final bool published;

  const UhpabUnit({
    required this.subjectId,
    required this.subjectName,
    required this.year,
    required this.semester,
    required this.mark,
    this.published = false,
  });

  /// Null if [text] is a mark out of 100 with at most one decimal.
  static String? markError(String text) {
    final value = text.trim();
    final mark = RegExp(r'^\d{1,3}(\.\d)?$').hasMatch(value)
        ? double.parse(value)
        : null;
    return mark == null || mark > 100 ? 'Enter a mark from 0 to 100' : null;
  }

  factory UhpabUnit.fromMap(String subjectId, Map data) => UhpabUnit(
        subjectId: subjectId,
        subjectName: data['subjectName'] as String,
        year: (data['year'] as num).toInt(),
        semester: (data['semester'] as num).toInt(),
        mark: (data['mark'] as num).toDouble(),
        published: data['published'] == true,
      );

  Map<String, Object> toMap() => {
        'subjectName': subjectName,
        'year': year,
        'semester': semester,
        'mark': mark,
        'published': published,
      };

  UhpabUnit withPublished(bool value) => UhpabUnit(
        subjectId: subjectId,
        subjectName: subjectName,
        year: year,
        semester: semester,
        mark: mark,
        published: value,
      );

  UhpabGrade get grade => UhpabGrade.of(mark);

  bool get isRetake => mark < kUhpabPass;

  String get markLabel => mark == mark.roundToDouble()
      ? mark.toStringAsFixed(0)
      : mark.toStringAsFixed(1);

  /// For example `45 · F · Retake`.
  String get summary =>
      '$markLabel · ${grade.letter}${isRetake ? ' · Retake' : ''}';
}
