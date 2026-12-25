part of 'results_screen.dart';

/// One student's subjects for the semester: tap one to enter coursework.
/// UHPAB marks are entered on the student's sittings screen.
class ResultsStudentScreen extends StatefulWidget {
  final StudentRecord student;
  final List<Subject> subjects;

  const ResultsStudentScreen({
    super.key,
    required this.student,
    required this.subjects,
  });

  @override
  State<ResultsStudentScreen> createState() => _ResultsStudentScreenState();
}

class _ResultsStudentScreenState extends State<ResultsStudentScreen> {
  late Future<List<CourseworkEntry>> _entries = _load();

  Future<List<CourseworkEntry>> _load() =>
      CourseworkRepository().forStudent(widget.student.admissionNumber);

  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) {
      setState(() {
        _entries = _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.student.name)),
      body: FutureBuilder<List<CourseworkEntry>>(
        future: _entries,
        builder: (context, snap) {
          if (snap.hasError) {
            return const AppErrorDisplay(
              failure: UnknownFailure('Could not load the coursework.'),
            );
          }
          final data = snap.data;
          if (data == null) return const AppLoadingIndicator();
          final entries = {for (final e in data) e.subjectId: e};
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const AppIcon(AppIcons.checkBoxWithCheck),
                  title: const Text('UHPAB marks'),
                  subtitle: const Text('Pass, fail or missed, with the mark'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(
                    UhpabSittingsScreen(student: widget.student),
                  ),
                ),
              ),
              if (widget.subjects.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Add this class\'s subjects under Structure.'),
                ),
              for (final subject in widget.subjects)
                Card(
                  child: ListTile(
                    title: Text(subject.name),
                    subtitle: Text(_status(entries[subject.id])),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(
                      CourseworkScreen(
                        subject: subject,
                        admissionNumber: widget.student.admissionNumber,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String _status(CourseworkEntry? entry) {
    if (entry == null || entry.marks.isEmpty) return 'No coursework yet';
    final marks = entry.marks;
    return [
      'Coursework ${CourseworkMarks.format(marks.total)}/${CourseworkMarks.format(marks.max)}',
      if (!marks.isComplete) 'incomplete',
      if (marks.isRetake) 'retake',
      entry.statusLabel,
    ].join(' · ');
  }
}
