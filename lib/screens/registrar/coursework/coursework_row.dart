import 'package:material_ui/material_ui.dart';
import '../../../data/models/coursework.dart';
import '../../../data/models/coursework_settings.dart';
import '../../../data/models/coursework_sheet.dart';

/// One student on the class list.
class CourseworkRow {
  final String admissionNumber;
  final String name;

  /// What is in the database, null if nothing has been saved.
  CourseworkEntry? saved;

  /// The parts this row is marked in, and the pass mark that goes with them.
  final List<CourseworkComponent> parts;
  final double passPercent;

  /// The tutor's marks, while they are submitted and not yet taken. They fill
  /// the boxes; saving the row takes them.
  final TutorMark? tutor;

  final Map<String, TextEditingController> fields;

  CourseworkRow(
    this.admissionNumber,
    this.name,
    this.saved,
    this.parts,
    this.passPercent, {
    TutorMark? tutor,
  })  : tutor = tutor?.status == MarkStatus.submitted ? tutor : null,
        fields = {
          for (final part in parts)
            part.key: TextEditingController(
              text: _start(saved, tutor, part.key),
            ),
        };

  static String _start(CourseworkEntry? saved, TutorMark? tutor, String key) {
    final v = tutor?.status == MarkStatus.submitted
        ? tutor!.marks[key]
        : saved?.marks.values[key];
    return v == null ? '' : CourseworkMarks.format(v);
  }

  /// The marks come from a tutor who has submitted and nobody has taken yet.
  bool get fromTutor => tutor != null;

  String? errorFor(CourseworkComponent part) =>
      CourseworkMarks.errorFor(part, fields[part.key]!.text);

  bool get isValid => parts.every((p) => errorFor(p) == null);

  /// The marks as typed, leaving out blank and invalid ones.
  CourseworkMarks get marks => CourseworkMarks({
        for (final part in parts)
          if (errorFor(part) == null &&
              fields[part.key]!.text.trim().isNotEmpty)
            part.key: double.parse(fields[part.key]!.text.trim()),
      }, parts, passPercent);

  /// What the tutor submitted, for logging a correction.
  Map<String, double>? get tutorValues => tutor?.marks;

  bool get isChanged =>
      !isValid ||
      fromTutor ||
      !marks.sameAs(
          saved?.marks ?? CourseworkMarks(const {}, parts, passPercent));

  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
  }
}
