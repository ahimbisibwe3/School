// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'coursework_screen.dart';

extension _CourseworkLoading on _CourseworkScreenState {
  Future<void> _loadClass(Subject subject) async {
    setState(() {
      _subject = subject;
      _clearRows();
    });
    final load = _load;
    try {
      final entries = {
        for (final e in await _repository.forSubject(subject.id)) e.admissionNumber: e,
      };
      _settings = await CourseworkSettingsRepository().load();
      final parts = _settings.componentsFor(subject.id);
      var tutorMarks = <String, TutorMark>{};
      try {
        tutorMarks = await _sheets.marksForSubject(subject.id);
        _tutorAll = tutorMarks;
      } catch (_) {
        // The coursework still opens without the tutors' marks.
      }
      CourseworkRow newRow(String number, String name, CourseworkEntry? entry) {
        // A published result keeps the parts and pass mark it was given; a
        // draft follows the Registrar's current settings.
        final fixed = entry != null && entry.published;
        return CourseworkRow(
          number,
          name,
          entry,
          fixed ? entry.marks.parts : parts,
          fixed ? entry.marks.passPercent : _settings.passPercent,
          tutor: tutorMarks[number],
        );
      }

      if (!mounted) return;
      final List<StudentRecord> students =
          await context.read<EnrolledStudentsProvider>().watch().first;
      final rows = <CourseworkRow>[];
      for (final student in students) {
        final entry = entries.remove(student.admissionNumber);
        final inClass = student.programType == subject.programType &&
            student.year == subject.year &&
            student.semester == subject.semester &&
            student.isEnrolled &&
            attendsWithSet(student.setNumber, widget.setNumber);
        // Keep students with marks listed after they move on.
        if (inClass || entry != null) {
          rows.add(newRow(student.admissionNumber, student.name, entry));
        }
      }
      // Marks of someone no longer in a class (graduated, left): their name is
      // looked up among all students, which is rare and costs one load.
      if (entries.isNotEmpty) {
        final names = {
          for (final s in await StudentRepository().watchAllStudents().first)
            s.admissionNumber: s.name,
        };
        for (final entry in entries.values) {
          rows.add(newRow(entry.admissionNumber,
              names[entry.admissionNumber] ?? entry.admissionNumber, entry));
        }
      }
      final only = widget.admissionNumber;
      if (only != null) {
        for (final row in rows) {
          if (row.admissionNumber != only) row.dispose();
        }
        rows.removeWhere((row) => row.admissionNumber != only);
      }
      rows.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      if (!mounted || load != _load) {
        for (final row in rows) {
          row.dispose();
        }
        return;
      }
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
