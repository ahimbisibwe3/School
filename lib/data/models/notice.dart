import 'package:cloud_firestore/cloud_firestore.dart';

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

/// Message to one person, who can only read and mark it read.
class Notice {
  final String id;
  final String toUid;

  /// A [NoticeKind.wire] value.
  final String kind;
  final String title;
  final String body;
  final String fromName;
  final DateTime createdAt;

  /// Push previews hide content when true; the recipient can still read it in-app.
  final bool sensitive;

  /// Null until the recipient has read it.
  final DateTime? readAt;

  /// Null unless the recipient filed it away; archived notices leave the inbox.
  final DateTime? archivedAt;

  /// What the notice is about, so a screen can link to it later.
  final ({String type, String id})? ref;

  const Notice({
    required this.id,
    required this.toUid,
    required this.kind,
    required this.title,
    required this.body,
    required this.fromName,
    required this.createdAt,
    this.sensitive = false,
    this.readAt,
    this.archivedAt,
    this.ref,
  });

  bool get isRead => readAt != null;

  bool get isArchived => archivedAt != null;

  String get kindLabel => NoticeKind.labelFor(kind);

  factory Notice.fromMap(String id, Map<String, dynamic> data) {
    final ref = data['ref'];
    return Notice(
      id: id,
      toUid: data['toUid'] as String? ?? '',
      kind: data['kind'] as String? ?? '',
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      fromName: data['fromName'] as String? ?? '',
      // A notice just written on this device has no server time yet.
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      sensitive: data['sensitive'] == true,
      readAt: (data['readAt'] as Timestamp?)?.toDate(),
      archivedAt: (data['archivedAt'] as Timestamp?)?.toDate(),
      ref: ref is Map && ref['type'] is String && ref['id'] is String
          ? (type: ref['type'] as String, id: ref['id'] as String)
          : null,
    );
  }
}
