// ignore_for_file: invalid_use_of_protected_member
part of 'results_screen.dart';

extension _ResultsStudentsScreenStateOpen on _ResultsStudentsScreenState {
  /// Opens [page], then reloads the progress it may have changed.
  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) {
      setState(() {
        _marks = _load();
      });
    }
  }

  Future<_ClassMarks> _load() async {
    final subjects = await StructureRepository().subjectsFor(
      widget.programType,
      year: widget.year,
      semester: widget.semester,
    );
    final repository = CourseworkRepository();
    final found = await Future.wait([
      for (final subject in subjects) repository.forSubject(subject.id),
    ]);
    final byStudent = <String, Map<String, CourseworkEntry>>{};
    for (final entries in found) {
      for (final e in entries) {
        (byStudent[e.admissionNumber] ??= {})[e.subjectId] = e;
      }
    }
    return (subjects: subjects, byStudent: byStudent);
  }

  Widget _subjectList(List<Subject> subjects) {
    if (subjects.isEmpty) {
      return const AppEmptyState(
        icon: Icons.menu_book,
        title: 'No subjects',
        message: 'Add this class\'s subjects under Structure.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final subject in subjects)
          Card(
            child: ListTile(
              title: Text(subject.name),
              subtitle: const Text('Enter coursework for the whole class'),
              trailing: IconButton(
                icon: const AppIcon(AppIcons.clipboard),
                tooltip: 'View classwork',
                onPressed: () => _open(
                  SubjectClassworkScreen(
                    subjectId: subject.id,
                    subjectName: subject.name,
                  ),
                ),
              ),
              onTap: () => _open(CourseworkScreen(subject: subject)),
            ),
          ),
      ],
    );
  }
}
