part of 'admission.dart';

/// A submitted application as staff see it. The Bursar's list holds only the
/// fields needed to match money to a person.
class AdmissionRecord {
  final Map<String, dynamic> data;
  const AdmissionRecord(this.data);

  String text(String key) => data[key] as String? ?? '';

  String get id => text('id');
  String get reference => text('reference');
  String get fullName => text('fullName');
  String get intake => text('intake');
  String get paymentStatus => text('paymentStatus');

  /// `passed`, `not_admitted`, or empty before the interview is recorded.
  String get interviewResult =>
      (data['interview'] as Map?)?['result'] as String? ?? '';
  String get interviewNote =>
      (data['interview'] as Map?)?['note'] as String? ?? '';
  String get interviewDate =>
      (data['interview'] as Map?)?['date'] as String? ?? '';

  /// The mark out of 100 the applicant scored; null before it is recorded.
  num? get interviewScore => (data['interview'] as Map?)?['score'] as num?;

  /// Where the admission letter stands: empty before one is saved, then
  /// `draft`, `awaiting_review`, `confirmed` or `sent`.
  String get letterStatus => (data['letter'] as Map?)?['status'] as String? ?? '';

  /// The programme type the letter was drafted for; empty before a draft.
  String get letterTrack => (data['letter'] as Map?)?['track'] as String? ?? '';

  /// The admission number given on admission; empty until then.
  String get admittedNumber => text('admittedNumber');

  /// `new`, `contacted`, `rejected` or `admitted`.
  String get stage => admittedNumber.isNotEmpty
      ? 'admitted'
      : const ['contacted', 'rejected'].contains(text('stage'))
          ? text('stage')
          : 'new';

  String get rejectionReason => text('rejectionReason');

  List<String> get programmes =>
      ((data['programmes'] as List?) ?? const []).cast<String>();

  List<({String subject, String grade})> get grades => [
        for (final g in (data['grades'] as List?) ?? const [])
          (subject: g['subject'] as String, grade: g['grade'] as String),
      ];

  Map<String, dynamic> get _payment =>
      (data['payment'] as Map?)?.cast<String, dynamic>() ?? const {};

  String get method => _payment['method'] as String? ?? 'school';
  String get payerPhone => _payment['payerPhone'] as String? ?? '';
  String get transactionId => _payment['transactionId'] as String? ?? '';

  /// Whether [query] is part of the name, reference or transaction ID.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return [fullName, reference, transactionId]
        .any((v) => v.toLowerCase().contains(q));
  }
}
