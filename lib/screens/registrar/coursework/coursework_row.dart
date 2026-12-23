import 'package:material_ui/material_ui.dart';
import '../../../data/models/coursework.dart';

/// One student on the class list.
class CourseworkRow {
  final String admissionNumber;
  final String name;

  /// What is in the database, null if nothing has been saved.
  CourseworkEntry? saved;

  final Map<String, TextEditingController> fields;

  CourseworkRow(this.admissionNumber, this.name, this.saved)
      : fields = {
          for (final part in kCourseworkParts)
            part.key: TextEditingController(
              text: saved?.marks.values[part.key] == null
                  ? ''
                  : CourseworkMarks.format(saved!.marks.values[part.key]!),
            ),
        };

  String? errorFor(CourseworkPart part) =>
      CourseworkMarks.errorFor(part, fields[part.key]!.text);

  bool get isValid => kCourseworkParts.every((p) => errorFor(p) == null);

  /// The marks as typed, leaving out blank and invalid ones.
  CourseworkMarks get marks => CourseworkMarks({
        for (final part in kCourseworkParts)
          if (errorFor(part) == null &&
              fields[part.key]!.text.trim().isNotEmpty)
            part.key: double.parse(fields[part.key]!.text.trim()),
      });

  bool get isChanged =>
      !isValid || !marks.sameAs(saved?.marks ?? const CourseworkMarks());

  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
  }
}
