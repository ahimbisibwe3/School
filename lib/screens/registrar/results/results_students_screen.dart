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
}
