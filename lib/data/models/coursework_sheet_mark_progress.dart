part of 'coursework_sheet.dart';

/// How far the marking of one sheet has got.
class MarkProgress {
  final int total;
  final int draft;
  final int submitted;
  final int returned;
  final int accepted;

  const MarkProgress({
    required this.total,
    this.draft = 0,
    this.submitted = 0,
    this.returned = 0,
    this.accepted = 0,
  });

  factory MarkProgress.of(CourseworkSheet sheet, Map<String, TutorMark> marks) {
    var draft = 0, submitted = 0, returned = 0, accepted = 0;
    for (final s in sheet.roster) {
      switch (marks[s.admissionNumber]?.status) {
        case MarkStatus.draft:
          draft++;
        case MarkStatus.submitted:
          submitted++;
        case MarkStatus.returned:
          returned++;
        case MarkStatus.accepted:
          accepted++;
        case null:
          break;
      }
    }
    return MarkProgress(
      total: sheet.roster.length,
      draft: draft,
      submitted: submitted,
      returned: returned,
      accepted: accepted,
    );
  }

  /// Students the tutor has not sent yet (not started, draft or sent back).
  int get waitingOnTutor => total - submitted - accepted;

  /// Everything is with the Registrar or done.
  bool get tutorDone => total > 0 && waitingOnTutor == 0;

  String get line {
    final parts = [
      '${submitted + accepted} of $total sent',
      if (returned > 0) '$returned sent back',
      if (accepted > 0) '$accepted taken',
    ];
    return parts.join(' · ');
  }
}
