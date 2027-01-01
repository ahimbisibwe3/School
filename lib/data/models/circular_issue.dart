import 'carried_balance.dart';
import 'circular.dart';
import 'circular_class.dart';
import 'circular_dates.dart';
import 'circular_issue_parts.dart';
import 'student_draft.dart';

export 'circular_issue_parts.dart';

part 'circular_issue_check.dart';
part 'circular_issue_build.dart';
part 'circular_issue_make.dart';

enum IssueKind { built, file }

/// A student's own circular once it has been given to him. Either a frozen
/// copy of the built circular ([snapshot]) or an uploaded [file]. Never
/// deleted; an error is corrected, and the correction is logged.
class CircularIssue {
  static const maxCorrections = 10;

  final String semester;
  final String paymentNumber;
  final IssueKind kind;
  final String classKey;
  final Map<String, dynamic>? snapshot;
  final IssuedFile? file;
  final DateTime? issuedAt;
  final List<CircularCorrection> corrections;

  const CircularIssue({
    required this.semester,
    required this.paymentNumber,
    required this.kind,
    required this.classKey,
    this.snapshot,
    this.file,
    this.issuedAt,
    this.corrections = const [],
  });

  static String idFor(String semester, String paymentNumber) =>
      '${semester}_$paymentNumber';

  String get id => idFor(semester, paymentNumber);

  /// A frozen copy of what this student is given: the shared wording, his
  /// class block, his dates and his own balance from before.
  factory CircularIssue.built(
    Circular circular,
    CircularClass block,
    String paymentNumber, {
    CircularDates? dates,
    CarriedBalance? balance,
    List<Map<String, String>> bio = const [],
  }) =>
      _issueBuilt(circular, block, paymentNumber, dates, balance, bio);

  /// A frozen copy of a student's circular as the Bursar edited it.
  factory CircularIssue.fromDraft(
    String semester,
    String paymentNumber,
    StudentDraft draft,
  ) =>
      _issueFromDraft(semester, paymentNumber, draft);

  factory CircularIssue.uploaded(
    String semester,
    String paymentNumber,
    String classKey,
    IssuedFile file,
  ) =>
      _issueUploaded(semester, paymentNumber, classKey, file);

  factory CircularIssue.fromMap(Map<String, dynamic> m, {DateTime? issuedAt}) =>
      _issueFromMap(m, issuedAt);

  /// Without the stamp and `issuedAt`, which the repository adds.
  Map<String, dynamic> toMap() => _issueToMap(this);

  bool get isCorrected => corrections.isNotEmpty;

  /// The content that a correction would replace, kept in the log.
  Map<String, dynamic> get content =>
      kind == IssueKind.file ? {'file': file!.toMap()} : {'snapshot': snapshot};

  /// This issue with its content replaced by [next] and the change logged.
  CircularIssue correctedWith(
    CircularIssue next, {
    required String reason,
    required String by,
    required DateTime at,
  }) =>
      _issueCorrected(this, next, reason, by, at);
}
