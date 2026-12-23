part of 'admission.dart';

class ApplicationState {
  /// `unpaid`, `awaiting`, `confirmed` or `rejected`.
  final String paymentStatus;
  final String paymentReason;
  final String intake;
  final List<String> programmes;
  final AdmissionReceipt? receipt;

  /// `new`, `contacted`, `rejected` or `admitted`.
  final String stage;

  /// Why the application was not accepted; empty otherwise.
  final String reason;

  /// The admission number, once admitted.
  final String admittedNumber;
  final InterviewOutcome? interview;
  final AdmissionLetter? admission;

  /// What the applicant typed, for downloading their application again.
  final ApplicantCopy? copy;
  const ApplicationState({
    required this.paymentStatus,
    required this.paymentReason,
    required this.intake,
    required this.programmes,
    this.receipt,
    this.stage = 'new',
    this.reason = '',
    this.admittedNumber = '',
    this.interview,
    this.admission,
    this.copy,
  });

  factory ApplicationState.fromJson(Map<String, dynamic> data) {
    final r = data['receipt'];
    final i = data['interview'];
    final a = data['admission'];
    final c = data['application'];
    return ApplicationState(
      copy: c is Map ? ApplicantCopy(c.cast<String, dynamic>()) : null,
      paymentStatus: data['paymentStatus'] as String? ?? 'unpaid',
      paymentReason: data['paymentReason'] as String? ?? '',
      intake: data['intake'] as String? ?? '',
      programmes: ((data['programmes'] as List?) ?? const []).cast<String>(),
      stage: data['stage'] as String? ?? 'new',
      reason: data['reason'] as String? ?? '',
      admittedNumber: data['admittedNumber'] as String? ?? '',
      receipt: r is Map
          ? AdmissionReceipt(
              reference: r['reference'] as String,
              fullName: r['fullName'] as String,
              amount: (r['amount'] as num).toInt(),
              method: r['method'] as String,
              transactionId: r['transactionId'] as String? ?? '',
              confirmedAt: DateTime.tryParse('${r['confirmedAt']}'),
            )
          : null,
      interview: i is Map
          ? InterviewOutcome(
              i['result'] as String? ?? '',
              i['note'] as String? ?? '',
              i['date'] as String? ?? '',
            )
          : null,
      admission:
          a is Map ? AdmissionLetter.fromJson(a.cast<String, dynamic>()) : null,
    );
  }

  String get paymentLabel => switch (paymentStatus) {
        'confirmed' => 'Payment confirmed',
        'awaiting' => 'Payment awaiting confirmation',
        'rejected' => 'Payment not accepted',
        _ => 'Not yet paid',
      };
}

/// The stage names shown to staff and applicants.
String stageLabel(String stage) => switch (stage) {
      'contacted' => 'Contacted',
      'rejected' => 'Not accepted',
      'admitted' => 'Admitted',
      _ => 'New',
    };

typedef AdmissionFile = ({String file, String name});
