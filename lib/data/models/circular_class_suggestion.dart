import '../../core/constants/academic_structure.dart';
import 'circular_class.dart';
import 'student_record.dart';

/// The first class the Registrar has students in that this circular has no
/// fee block for yet, in track, year then semester order. Null when every
/// class with students already has one. Only a starting point for the picker.
({ProgramType type, int year, int semester})? nextClassWithoutBlock(
  Iterable<StudentRecord> students,
  Iterable<CircularClass> blocks,
) {
  final has = {
    for (final b in blocks) '${b.programType.name}_${b.year}_${b.semester}',
  };
  final classes = <({ProgramType type, int year, int semester})>{
    for (final s in students)
      if (s.movedTo == null && s.status.isEnrolled)
        (type: s.programType, year: s.year, semester: s.semester),
  }.toList()
    ..sort((a, b) {
      if (a.type != b.type) return a.type.index.compareTo(b.type.index);
      if (a.year != b.year) return a.year.compareTo(b.year);
      return a.semester.compareTo(b.semester);
    });
  for (final c in classes) {
    if (!has.contains('${c.type.name}_${c.year}_${c.semester}')) return c;
  }
  return null;
}

/// The classes a set has students in now, in track, year then semester order.
/// A retake set (such as 24.5) has none of its own, so it gives none.
List<({ProgramType type, int year, int semester})> classesOfSet(
  Iterable<StudentRecord> students,
  int setNumber,
) {
  final found = <({ProgramType type, int year, int semester})>{
    for (final s in students)
      if (s.movedTo == null && s.status.isEnrolled && s.setNumber == setNumber)
        (type: s.programType, year: s.year, semester: s.semester),
  }.toList()
    ..sort((a, b) {
      if (a.type != b.type) return a.type.index.compareTo(b.type.index);
      if (a.year != b.year) return a.year.compareTo(b.year);
      return a.semester.compareTo(b.semester);
    });
  return found;
}
