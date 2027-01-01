part of 'class_standard_units.dart';

/// The catalogue units this semester of a programme does not have yet, ticked
/// by default; the Registrar can rename one before adding.
class ClassStandardUnits extends StatefulWidget {
  final ProgramType track;
  final int year;
  final int semester;

  /// Every subject of the programme, so a moved unit is not offered again.
  final List<Subject> subjects;

  const ClassStandardUnits({
    super.key,
    required this.track,
    required this.year,
    required this.semester,
    required this.subjects,
  });

  @override
  State<ClassStandardUnits> createState() => _ClassStandardUnitsState();
}
