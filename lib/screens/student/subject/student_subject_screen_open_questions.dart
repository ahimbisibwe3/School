part of 'student_subject_screen.dart';

extension _StudentSubjectScreenStateOpenQuestions on _StudentSubjectScreenState {
  void _openQuestions(String subjectId) {
    final number =
        context.read<StudentProvider>().currentStudent?.studentNumber;
    if (number == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MyQuestionsScreen(
        studentKey: StudentNumber.bioKey(number),
        subjectId: subjectId,
      ),
    ));
  }

  Subject? _resolveSubject() {
    final extra = GoRouterState.of(context).extra;
    if (extra is Subject) return extra;
    return null;
  }
}
