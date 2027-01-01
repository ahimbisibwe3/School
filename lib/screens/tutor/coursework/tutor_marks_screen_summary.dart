part of 'tutor_marks_screen.dart';

extension _TutorMarksScreenStateSummary on _TutorMarksScreenState {
  String _summary(String admission) {
    final marks = _marksOf(admission);
    if (marks == null || marks.isEmpty) return '';
    final grade = _settings.gradeFor(marks, sheet.subjectId);
    if (grade == null) return '';
    final pct = CourseworkSettings.fmt(_settings.percentOf(marks, sheet.subjectId));
    return '$pct% · $grade${_settings.isRetake(marks, sheet.subjectId) ? ' · Retake' : ''}';
  }
}
