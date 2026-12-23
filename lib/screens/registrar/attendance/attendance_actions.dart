// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'attendance_screen.dart';

extension _AttendanceActions on _AttendanceScreenState {
  Future<void> _loadClass(Subject subject) async {
    LastClass.saveSubject('attendance', subject);
    setState(() {
      _subject = subject;
      _clearRows();
    });
    final load = _load;
    try {
      final recorded = await _repository.forSubject(subject.id);
      final students = await StudentRepository().watchAllStudents().first;
      if (!mounted || load != _load) return;
      final rows = <AttendanceRow>[];
      for (final student in students) {
        final saved = recorded.remove(student.admissionNumber);
        final inClass = student.programType == subject.programType &&
            student.year == subject.year &&
            student.semester == subject.semester &&
            student.isEnrolled;
        // Students with a record stay listed, so it can be corrected.
        if (inClass || saved != null) {
          rows.add(AttendanceRow(student.admissionNumber, student.name, saved));
        }
      }
      for (final entry in recorded.entries) {
        rows.add(AttendanceRow(entry.key, entry.key, entry.value));
      }
      rows.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      setState(() => _rows = rows);
    } catch (e) {
      if (!mounted || load != _load) return;
      setState(
        () => _error = e is AppFailure
            ? e
            : const CourseworkFailure(
                'Could not load the class. Check your connection and try '
                'again.',
              ),
      );
    }
  }
}
