part of 'circular_issue.dart';

CircularIssue _issueFromDraft(
  String semester,
  String paymentNumber,
  StudentDraft draft,
) =>
      CircularIssue(
        semester: semester,
        paymentNumber: paymentNumber,
        kind: IssueKind.built,
        classKey: draft.block.classKey,
        snapshot: draft.toSnapshot(),
      );

CircularIssue _issueUploaded(
  String semester,
  String paymentNumber,
  String classKey,
  IssuedFile file,
) =>
      CircularIssue(
        semester: semester,
        paymentNumber: paymentNumber,
        kind: IssueKind.file,
        classKey: classKey,
        file: file,
      );
