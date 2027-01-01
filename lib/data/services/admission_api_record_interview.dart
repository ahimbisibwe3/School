part of 'admission_api.dart';

extension AdmissionApiRecordInterview on AdmissionApi {
  /// Registrar and assistants: how the interview went. [result] is `passed`
  /// or `not_admitted` (which needs a reason in [note]). A pass needs the
  /// [score], from 0 to 100.
  Future<void> recordInterview(
    String id,
    String result, {
    String note = '',
    String date = '',
    num? score,
  }) async {
    await _send('POST', '/admissions/applications/$id/interview',
        json: {
          'result': result,
          'note': note,
          if (date.isNotEmpty) 'date': date,
          if (score != null) 'score': score,
        },
        staff: true);
  }

  Future<void> saveOfferTemplate(String requirements, String schoolInfo) async {
    await _send('PUT', '/admissions/offer-template',
        json: {'requirements': requirements, 'schoolInfo': schoolInfo},
        staff: true);
  }

  /// The applicant's phone, so a push can say the application has an update.
  Future<void> registerDevice(
    String reference,
    String phone,
    String token,
  ) async {
    await _send('POST', '/admissions/device',
        json: {'reference': reference, 'phone': phone, 'token': token});
  }

  /// Bursar and assistants.
  Future<List<AdmissionRecord>> payments() async {
    final data = await _send('GET', '/admissions/payments', staff: true);
    return [
      for (final row in data['payments'] as List)
        AdmissionRecord((row as Map).cast<String, dynamic>()),
    ];
  }

  /// Bursar only. [decision] is `confirm`, `reject` or `cash`.
  Future<void> decidePayment(
    AdmissionRecord record,
    String decision, {
    String reason = '',
  }) async {
    await _send('POST', '/admissions/applications/${record.id}/payment',
        json: {
          'decision': decision,
          'transactionId': record.transactionId,
          'reason': reason,
        },
        staff: true);
  }

  /// Bursar only.
  Future<void> savePaymentMethods(List<PayTo> methods) async {
    await _send('PUT', '/admissions/payment-details',
        json: {
          'methods': [
            for (final m in methods)
              {'method': m.method, 'number': m.number, 'name': m.name},
          ],
        },
        staff: true);
  }
}
