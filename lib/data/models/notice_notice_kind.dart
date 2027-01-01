part of 'notice.dart';

/// Notice type; wire name matches the rules.
enum NoticeKind {
  disciplineOutcome('discipline_outcome', 'Discipline outcome'),
  verificationResult('verification_result', 'Verification'),
  postRemoved('post_removed', 'Post removed'),
  trashReminder('trash_reminder', 'Trash reminder'),
  trashCleaned('trash_cleaned', 'Trash cleaned'),
  semesterRollover('semester_rollover', 'Students moved up'),
  calendarMissing('calendar_missing', 'Semester dates'),
  directMessage('direct_message', 'Message'),
  directorEvent('director_event', 'Director update'),
  studentClaimRequest('student_claim_request', 'Student verification'),
  signatureRequest('signature_request', 'Signature needed'),
  documentReturned('document_returned', 'Document returned'),
  studentQuestion('student_question', 'Student question'),
  approvalRequest('approval_request', 'Approval waiting'),
  staffApplication('staff_application', 'Staff application'),
  admissionApplication('admission_application', 'Admission application'),
  studentClaim('student_claim', 'Student account'),
  stockAlert('stock_alert', 'Drug stock'),
  marksReturned('marks_returned', 'Marks sent back'),
  disciplineReportFiled('discipline_report_filed', 'Discipline report'),
  suggestionReceived('suggestion_received', 'Suggestion box');

  final String wire;
  final String label;
  const NoticeKind(this.wire, this.label);

  /// The label for a stored kind; unknown kinds still show as a notice.
  static String labelFor(String wire) {
    for (final k in NoticeKind.values) {
      if (k.wire == wire) return k.label;
    }
    return 'Notice';
  }
}
