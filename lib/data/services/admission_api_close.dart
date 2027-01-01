part of 'admission_api.dart';

extension AdmissionApiClose on AdmissionApi {
  void close() => _client.close();

  Future<List<AdmissionIntake>> openIntakes() async {
    final data = await _send('GET', '/admissions/intakes');
    return [
      for (final i in data['intakes'] as List)
        (id: i['id'] as String, label: i['label'] as String),
    ];
  }

  Future<PaymentDetails> paymentDetails() async => PaymentDetails.fromJson(
      await _send('GET', '/admissions/payment-details'));

  Future<AdmissionDraft> start(Map<String, dynamic> form) async {
    final data = await _send('POST', '/admissions/applications', json: form);
    return (id: data['id'] as String, token: data['token'] as String);
  }

  Future<void> uploadPhoto(AdmissionDraft draft, Uint8List jpeg) async {
    await _send('PUT', '/admissions/applications/${draft.id}/photo',
        query: {'name': 'passport.jpg'}, bytes: jpeg, token: draft.token);
  }

  /// The screenshot of the payment message, sent before the application.
  /// It replaces an earlier one.
  Future<void> uploadPaymentProof(
    AdmissionDraft draft,
    String name,
    Uint8List bytes,
  ) async {
    await _send('PUT', '/admissions/applications/${draft.id}/proof',
        query: {'name': name}, bytes: bytes, token: draft.token);
  }

  /// A new screenshot after the first was refused. Found by reference and phone.
  Future<void> resendPaymentProof(
    String reference,
    String phone,
    String name,
    Uint8List bytes,
  ) async {
    await _send('PUT', '/admissions/payment-proof',
        query: {'name': name},
        bytes: bytes,
        headers: {
          'X-Application-Reference': reference,
          'X-Application-Phone': phone,
        });
  }

  /// Returns the name the Worker stored it under.
  Future<String> uploadDocument(
    AdmissionDraft draft,
    String name,
    Uint8List bytes,
  ) async {
    final data = await _send(
        'POST', '/admissions/applications/${draft.id}/documents',
        query: {'name': name}, bytes: bytes, token: draft.token);
    return data['file'] as String;
  }

  Future<void> removeDocument(AdmissionDraft draft, String file) async {
    await _send('DELETE', '/admissions/applications/${draft.id}/documents/$file',
        token: draft.token);
  }

  /// Returns the reference number.
  Future<String> submit(AdmissionDraft draft, PaymentClaim payment) async {
    final data = await _send(
        'POST', '/admissions/applications/${draft.id}/submit',
        json: {'payment': payment.toJson()}, token: draft.token);
    return data['reference'] as String;
  }

  Future<ApplicationState> status(String reference, String phone) async =>
      ApplicationState.fromJson(await _send('POST', '/admissions/status',
          json: {'reference': reference, 'phone': phone}));

  Future<void> sendPayment(
    String reference,
    String phone,
    PaymentClaim payment,
  ) async {
    await _send('POST', '/admissions/payment',
        json: {'reference': reference, 'phone': phone, ...payment.toJson()});
  }
}
