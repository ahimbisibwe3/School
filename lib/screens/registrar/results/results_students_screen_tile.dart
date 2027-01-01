part of 'results_screen.dart';

extension _ResultsStudentsScreenStateTile on _ResultsStudentsScreenState {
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
