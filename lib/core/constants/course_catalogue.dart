import 'academic_structure.dart';

part 'course_units_certificate.dart';
part 'course_units_diploma_extension.dart';
part 'course_units_diploma_direct.dart';

/// A course unit as the school's curriculum lists it.
class CourseUnit {
  final String code;
  final String title;
  const CourseUnit(this.code, this.title);

  /// What the subject is called in the app.
  String get subjectName => '$code $title';
}

/// Standard course units the Registrar is offered; others are typed in.
const Map<ProgramType, Map<(int, int), List<CourseUnit>>> kCourseCatalogue = {
  ProgramType.certificateNursing: _certificateNursing,
  ProgramType.certificateMidwifery: _certificateMidwifery,
  ProgramType.diplomaExtensionNursing: _diplomaExtensionNursing,
  ProgramType.diplomaExtensionMidwifery: _diplomaExtensionMidwifery,
  ProgramType.diplomaDirectNursing: _diplomaDirectNursing,
  ProgramType.diplomaDirectMidwifery: _diplomaDirectMidwifery,
};

List<CourseUnit> standardUnits(ProgramType programType, int year, int semester) =>
    kCourseCatalogue[programType]?[(year, semester)] ?? const [];

/// Fixed subject id, so a renamed unit is not offered again.
String standardSubjectId(ProgramType programType, CourseUnit unit) =>
    '${programType.name}_${unit.code.replaceAll(' ', '')}';

/// Whether the class already has this unit.
bool hasUnit(
  ProgramType programType,
  CourseUnit unit,
  Iterable<({String id, String name})> subjects,
) {
  String plain(String s) => s.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  final id = standardSubjectId(programType, unit);
  return subjects.any(
    (s) =>
        s.id == id ||
        // Every class has its own "Practicals", so that title alone says nothing.
        (unit.title != 'Practicals' && plain(s.name) == plain(unit.title)) ||
        plain(s.name).startsWith(plain(unit.code)),
  );
}
