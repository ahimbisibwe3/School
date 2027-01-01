part of 'circular_issue.dart';

CircularIssue _issueBuilt(
  Circular circular,
  CircularClass block,
  String paymentNumber,
  CircularDates? dates,
  CarriedBalance? balance,
  List<Map<String, String>> bio,
) =>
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

CircularIssue _issueFromMap(Map<String, dynamic> m, DateTime? issuedAt) =>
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

Map<String, dynamic> _issueToMap(CircularIssue i) => {
        'semester': i.semester,
        'paymentNumber': i.paymentNumber,
        'kind': i.kind == IssueKind.file ? 'file' : 'built',
        'classKey': i.classKey,
        if (i.snapshot != null) 'snapshot': i.snapshot,
        if (i.file != null) 'file': i.file!.toMap(),
        'corrections': [for (final c in i.corrections) c.toMap()],
      };

CircularIssue _issueCorrected(
  CircularIssue i,
  CircularIssue next,
  String reason,
  String by,
  DateTime at,
) =>
      CircularIssue(
        semester: i.semester,
        paymentNumber: i.paymentNumber,
        kind: next.kind,
        classKey: next.classKey,
        snapshot: next.snapshot,
        file: next.file,
        issuedAt: i.issuedAt,
        corrections: [
          ...i.corrections,
          CircularCorrection(
            at: at.toUtc().toIso8601String(),
            by: by,
            reason: reason.trim(),
            previous: i.content,
          ),
        ],
      );
