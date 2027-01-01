part of 'student_detail_screen.dart';

extension _StudentDetailSections on _StudentDetailScreenState {
  /// The subjects of the student's class, each with its tutors' names.
  Future<List<(Subject, String)>> _loadSubjects() async {
    final all = await StructureRepository()
        .watchSubjectsForTrack(_student.programType)
        .first;
    final tutors = TutorRepository();
    final names = {
      for (final t in await tutors.watchAllTutors().first) t.id: t.name,
    };
    final result = <(Subject, String)>[];
    for (final subject in all) {
      if (subject.year != _student.year ||
          subject.semester != _student.semester) {
        continue;
      }
      final assigned = await tutors.tutorIdsFor(subject.id);
      result.add((
        subject,
        assigned.map((id) => names[id]).whereType<String>().join(', '),
      ));
    }
    return result;
  }

  /// One failing section doesn't hide others.
  Widget _section<T>(Future<T> future, List<Widget> Function(T) build) =>
      FutureBuilder<T>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text('Could not load this. Open the student again.');
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: build(snapshot.data as T),
          );
        },
      );
}
