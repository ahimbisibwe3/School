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
  late final Future<_ClassMarks> _marks = _load();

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
        (byStudent[e.studentNumber] ??= {})[e.subjectId] = e;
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
    return Scaffold(
      appBar: AppBar(
        title: Text('Year ${widget.year} · Semester ${widget.semester}'),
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
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(track, style: Theme.of(context).textTheme.titleMedium),
              for (final student in students)
                _tile(context, student, marks),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, StudentRecord student, _ClassMarks marks) {
    final entries = marks.byStudent[student.studentNumber] ?? const {};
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
              ? '${student.studentNumber}\nNo subjects set up'
              : '${student.studentNumber}\n'
                  'Coursework $complete/$total · Published $published/$total',
        ),
        isThreeLine: true,
        trailing: Icon(
          total > 0 && published == total
              ? Icons.check_circle
              : Icons.chevron_right,
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ResultsStudentScreen(
              student: student,
              subjects: marks.subjects,
              entries: entries,
            ),
          ),
        ),
      ),
    );
  }
}
