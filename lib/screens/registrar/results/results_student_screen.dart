part of 'results_screen.dart';

/// One student's subjects for the semester, with their coursework so far.
class ResultsStudentScreen extends StatelessWidget {
  final StudentRecord student;
  final List<Subject> subjects;
  final Map<String, CourseworkEntry> entries;

  const ResultsStudentScreen({
    super.key,
    required this.student,
    required this.subjects,
    required this.entries,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(student.name)),
      body: subjects.isEmpty
          ? const AppEmptyState(
              icon: Icons.menu_book,
              title: 'No subjects',
              message: 'Add this class\'s subjects under Structure.',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final subject in subjects)
                  Card(
                    child: ListTile(
                      title: Text(subject.name),
                      subtitle: Text(_status(entries[subject.id])),
                    ),
                  ),
              ],
            ),
    );
  }

  String _status(CourseworkEntry? entry) {
    if (entry == null || entry.marks.isEmpty) return 'No coursework yet';
    final marks = entry.marks;
    return [
      'Coursework ${CourseworkMarks.format(marks.total)}/$kCourseworkMax',
      if (!marks.isComplete) 'incomplete',
      if (marks.isRetake) 'retake',
      entry.statusLabel,
    ].join(' · ');
  }
}
