import 'carried_balance.dart';
import 'circular.dart';
import 'circular_class.dart';
import 'circular_dates.dart';
import 'circular_issue_parts.dart';
import 'student_draft.dart';

export 'circular_issue_parts.dart';

part 'circular_issue_check.dart';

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
      CircularIssue(
        semester: circular.semester,
        paymentNumber: paymentNumber,
        kind: IssueKind.built,
        classKey: block.classKey,
        snapshot: {
          'title': circular.title,
          'intro': circular.intro,
          'closing': circular.closing,
          'payment': circular.payment.toMap(),
          'class': block.toMap(),
          'dates': dates?.toMap(),
          'balance': balance?.toMap(),
          'bio': bio,
          'hidden': circular.hidden,
        },
      );

  /// A frozen copy of a student's circular as the Bursar edited it.
  factory CircularIssue.fromDraft(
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

  factory CircularIssue.uploaded(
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

  factory CircularIssue.fromMap(Map<String, dynamic> m, {DateTime? issuedAt}) =>
      CircularIssue(
        semester: m['semester'] as String,
        paymentNumber: m['paymentNumber'] as String,
        kind: m['kind'] == 'file' ? IssueKind.file : IssueKind.built,
        classKey: m['classKey'] as String? ?? '',
        snapshot: m['snapshot'] == null
            ? null
            : Map<String, dynamic>.from(m['snapshot'] as Map),
        file: m['file'] == null
            ? null
            : IssuedFile.fromMap(Map<String, dynamic>.from(m['file'] as Map)),
        issuedAt: issuedAt,
        corrections: [
          for (final c in m['corrections'] as List? ?? const [])
            CircularCorrection.fromMap(Map<String, dynamic>.from(c as Map)),
        ],
      );

  /// Without the stamp and `issuedAt`, which the repository adds.
  Map<String, dynamic> toMap() => {
        'semester': semester,
        'paymentNumber': paymentNumber,
        'kind': kind == IssueKind.file ? 'file' : 'built',
        'classKey': classKey,
        if (snapshot != null) 'snapshot': snapshot,
        if (file != null) 'file': file!.toMap(),
        'corrections': [for (final c in corrections) c.toMap()],
      };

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
      CircularIssue(
        semester: semester,
        paymentNumber: paymentNumber,
        kind: next.kind,
        classKey: next.classKey,
        snapshot: next.snapshot,
        file: next.file,
        issuedAt: issuedAt,
        corrections: [
          ...corrections,
          CircularCorrection(
            at: at.toUtc().toIso8601String(),
            by: by,
            reason: reason.trim(),
            previous: content,
          ),
        ],
      );
}
