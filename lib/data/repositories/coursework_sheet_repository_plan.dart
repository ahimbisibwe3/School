part of 'coursework_sheet_repository.dart';

bool _same(Map<String, double> a, Map<String, double> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

Map<String, double> _doubles(Object? raw) => {
      if (raw is Map)
        for (final e in raw.entries)
          if (e.value is num) e.key as String: (e.value as num).toDouble(),
    };

List<CourseworkSheet> _sheetsFor(
  List<StudentRecord> students,
  List<Subject> subjects,
  CourseworkSettings settings,
) {
    final sheets = <CourseworkSheet>[];
    final active = students.where((s) => s.status == StudentStatus.active);
    for (final subject in subjects) {
      final inClass = active.where((s) =>
          s.programType == subject.programType &&
          s.year == subject.year &&
          s.semester == subject.semester);
      final sets = {
        for (final s in inClass)
          if (s.setNumber != null && !isRetakeSet(s.setNumber!)) s.setNumber!,
      };
      for (final set in sets) {
        final roster = [
          for (final s in inClass)
            if (attendsWithSet(s.setNumber, set))
              SheetStudent(s.admissionNumber, s.name),
        ]..sort((a, b) => a.name.compareTo(b.name));
        sheets.add(CourseworkSheet(
          id: CourseworkSheet.idFor(subject.id, set),
          subjectId: subject.id,
          subjectName: subject.name,
          programType: subject.programType.name,
          year: subject.year,
          semester: subject.semester,
          setNumber: set,
          roster: roster,
          components: settings.componentsFor(subject.id),
        ));
      }
    }
    return sheets;
}
