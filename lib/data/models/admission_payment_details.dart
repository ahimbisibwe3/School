part of 'admission.dart';

class PaymentDetails {
  final int amount;
  final List<PayTo> methods;
  const PaymentDetails(this.amount, this.methods);

  factory PaymentDetails.fromJson(Map<String, dynamic> data) => PaymentDetails(
        (data['amount'] as num?)?.toInt() ?? 50000,
        [
          for (final m in (data['methods'] as List?) ?? const [])
            (
              method: m['method'] as String,
              number: m['number'] as String,
              name: m['name'] as String,
            ),
        ],
      );
}

/// How the applicant says they paid. [method] is `mtn`, `airtel` or `school`.
class PaymentClaim {
  final String method;
  final String payerPhone;
  final String transactionId;
  const PaymentClaim.atSchool()
      : method = 'school',
        payerPhone = '',
        transactionId = '';
  const PaymentClaim.mobile(this.method, this.payerPhone, this.transactionId);

  Map<String, dynamic> toJson() => method == 'school'
      ? {'method': method}
      : {
          'method': method,
          'payerPhone': payerPhone,
          'transactionId': transactionId,
        };
}

String methodLabel(String method) => switch (method) {
      'mtn' => 'MTN Mobile Money',
      'airtel' => 'Airtel Money',
      _ => 'Paid at the school',
    };

class AdmissionReceipt {
  final String reference;
  final String fullName;
  final int amount;
  final String method;
  final String transactionId;
  final DateTime? confirmedAt;
  const AdmissionReceipt({
    required this.reference,
    required this.fullName,
    required this.amount,
    required this.method,
    required this.transactionId,
    this.confirmedAt,
  });
}

/// How the interview went, as the applicant is told.
class InterviewOutcome {
  /// `passed` or `not_admitted`.
  final String result;
  final String note;
  final String date;
  const InterviewOutcome(this.result, this.note, this.date);

  bool get passed => result == 'passed';
}
