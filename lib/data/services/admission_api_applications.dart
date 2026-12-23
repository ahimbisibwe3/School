part of 'admission_api.dart';

extension AdmissionApiApplications on AdmissionApi {
  // --- Staff ---

  /// Registrar and assistants: submitted applications, newest first.
  Future<List<AdmissionRecord>> applications() async {
    final data = await _send('GET', '/admissions/applications', staff: true);
    return [
      for (final row in data['applications'] as List)
        AdmissionRecord((row as Map).cast<String, dynamic>()),
    ];
  }

  Future<List<AdmissionFile>> files(String id) async {
    final data = await _send('GET', '/admissions/applications/$id/files',
        staff: true);
    return [
      for (final f in data['files'] as List)
        (file: f['file'] as String, name: f['name'] as String),
    ];
  }

  Future<Uint8List> fileBytes(String id, String file) async {
    final response = await _respond(
      http.Request('GET',
          Uri.parse('$_baseUrl/admissions/applications/$id/files/$file')),
      staff: true,
    );
    if (response.statusCode != 200) {
      throw AdmissionFailure(
          'Could not download the file.', response.statusCode);
    }
    return response.bodyBytes;
  }

  /// The applicant's own photo, for their printed copy; null if it cannot be
  /// fetched, in which case the copy is printed without it.
  Future<Uint8List?> myPhoto(String reference, String phone) async {
    final request = http.Request('POST', Uri.parse('$_baseUrl/admissions/photo'))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({'reference': reference, 'phone': phone});
    final response = await _respond(request);
    return response.statusCode == 200 ? response.bodyBytes : null;
  }

  /// Registrar's office: `new`, `contacted` or `rejected`. A rejection needs a
  /// reason, which the applicant sees.
  Future<void> decide(String id, String stage, {String reason = ''}) async {
    await _send('POST', '/admissions/applications/$id/decision',
        json: {'stage': stage, if (reason.isNotEmpty) 'reason': reason},
        staff: true);
  }

  /// Bursar's and Registrar's offices: the screenshot of the payment message.
  Future<Uint8List> paymentProofBytes(String id) async {
    final response = await _respond(
      http.Request('GET', Uri.parse('$_baseUrl/admissions/applications/$id/proof')),
      staff: true,
    );
    if (response.statusCode != 200) {
      throw AdmissionFailure(
          'Could not open the payment screenshot.', response.statusCode);
    }
    return response.bodyBytes;
  }

  /// Registrar and assistants: the application became this student, with the
  /// details of the admission letter (kept on a retry, so [offer] may be null).
  Future<void> markAdmitted(
    String id,
    String admissionNumber, {
    Map<String, dynamic>? offer,
  }) async {
    await _send('POST', '/admissions/applications/$id/admitted',
        json: {'admissionNumber': admissionNumber, if (offer != null) 'offer': offer},
        staff: true);
  }
}
