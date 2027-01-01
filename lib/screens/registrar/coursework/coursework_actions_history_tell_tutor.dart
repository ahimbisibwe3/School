part of 'coursework_screen.dart';

extension _CourseworkActionsHistoryTellTutor on _CourseworkScreenState {
  /// Tells the tutor, best effort: failing to send never undoes the send-back.
  Future<void> _tellTutor(CourseworkRow row, TutorMark tutor, String note) async {
    if (tutor.tutorId.isEmpty) return;
    try {
      final account = context.read<AuthProvider>().staffAccount;
      await NoticeRepository().send(
        toUid: tutor.tutorId,
        kind: NoticeKind.marksReturned,
        title: 'Marks sent back: ${row.name}',
        body: note,
        fromName: account?.name ?? '',
        ref: (type: 'tutor_marks', id: '${tutor.subjectId}_${tutor.admissionNumber}'),
      );
    } catch (_) {
      // The tutor still sees the note on the student's marks.
    }
  }
}
