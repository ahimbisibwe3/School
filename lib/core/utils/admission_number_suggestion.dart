import '../../data/models/student_record.dart';
import '../constants/academic_structure.dart';

String _plain(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

/// The admission number the Registrar holds for the student with this name
/// in this programme, when exactly one such student has one. Null when none
/// or more than one match, so a wrong number is never offered.
String? suggestAdmissionNumber(
  String name,
  ProgramType programme,
  Iterable<StudentRecord> students,
) {
  final wanted = _plain(name);
  if (wanted.isEmpty) return null;
  final matches = {
    for (final s in students)
      if (s.movedTo == null &&
          s.programType == programme &&
          s.admissionNumber.isNotEmpty &&
          _plain(s.name) == wanted)
        s.admissionNumber,
  };
  return matches.length == 1 ? matches.first : null;
}
