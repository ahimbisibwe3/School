part of 'results_screen.dart';

/// The class's subjects, and each student's coursework by subject ID.
typedef _ClassMarks = ({
  List<Subject> subjects,
  Map<String, Map<String, CourseworkEntry>> byStudent,
});

/// The students of one class, each with their coursework progress.
class ResultsStudentsScreen extends StatefulWidget {
  final ProgramType programType;
  final int year;
  final int semester;
  final List<StudentRecord> students;

  const ResultsStudentsScreen({
    super.key,
    required this.programType,
    required this.year,
    required this.semester,
    required this.students,
  });

  @override
  State<ResultsStudentsScreen> createState() => _ResultsStudentsScreenState();
}

class _ResultsStudentsScreenState extends State<ResultsStudentsScreen> {
  late Future<_ClassMarks> _marks = _load();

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

  @override
  Widget build(BuildContext context) {
    final students = [...widget.students]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final track = kTrackDefinitions[widget.programType]?.label ??
        widget.programType.name;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Year ${widget.year} · Semester ${widget.semester}'),
          bottom: const TabBar(
            tabs: [Tab(text: 'By student'), Tab(text: 'By subject')],
          ),
        ),
        body: FutureBuilder<_ClassMarks>(
          future: _marks,
          builder: (context, snap) {
            if (snap.hasError) {
              return const AppErrorDisplay(
                failure: UnknownFailure('Could not load the class.'),
              );
            }
            final marks = snap.data;
            if (marks == null) return const AppLoadingIndicator();
            return TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(track, style: Theme.of(context).textTheme.titleMedium),
                    for (final student in students)
                      _tile(context, student, marks),
                  ],
                ),
                _subjectList(marks.subjects),
              ],
            );
          },
        ),
      ),
    );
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

  Widget _tile(BuildContext context, StudentRecord student, _ClassMarks marks) {
    final entries = marks.byStudent[student.admissionNumber] ?? const {};
    final total = marks.subjects.length;
    final complete = [
      for (final s in marks.subjects)
        if (entries[s.id]?.marks.isComplete ?? false) s,
    ].length;
    final published = [
      for (final s in marks.subjects)
        if (entries[s.id]?.published ?? false) s,
    ].length;
    return Card(
      child: ListTile(
        title: Text(student.name),
        subtitle: Text(
          total == 0
              ? '${student.admissionNumber}\nNo subjects set up'
              : '${student.admissionNumber}\n'
                  'Coursework $complete/$total · Published $published/$total',
        ),
        isThreeLine: true,
        trailing: Icon(
          total > 0 && published == total
              ? Icons.check_circle
              : Icons.chevron_right,
        ),
        onTap: () => _open(
          ResultsStudentScreen(student: student, subjects: marks.subjects),
        ),
      ),
    );
  }
}
