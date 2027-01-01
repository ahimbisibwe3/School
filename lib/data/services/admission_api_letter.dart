part of 'admission_api.dart';

extension AdmissionApiLetter on AdmissionApi {
  /// Registrar and assistants: saves the letter's own details as a draft. The
  /// tuition and requirements come from the class the Bursar set up for
  /// [track] (a programme type name), so none are sent.
  Future<void> saveLetter(
    String id, {
    required String track,
    required Map<String, dynamic> details,
  }) async {
    await _send('POST', '/admissions/applications/$id/letter',
        json: {...details, 'track': track}, staff: true);
  }

  /// Registrar and assistants: puts the saved draft up for review.
  Future<void> submitLetter(String id) async {
    await _send('POST', '/admissions/applications/$id/letter/review',
        json: const <String, dynamic>{}, staff: true);
  }

  /// Registrar and assistants: throws the Worker's reason if the letter cannot
  /// be sent yet. Nothing is changed, so it is safe to call before admitting.
  Future<void> checkLetterReady(String id) async {
    await _send('POST', '/admissions/applications/$id/letter/ready',
        json: const <String, dynamic>{}, staff: true);
  }

  /// Bursar only: confirms the letter against the class values as they are now.
  Future<void> confirmLetter(String id) async {
    await _send('POST', '/admissions/applications/$id/letter/confirm',
        json: const <String, dynamic>{}, staff: true);
  }

  /// Bursar's office: letters waiting for review.
  Future<List<LetterToConfirm>> lettersToConfirm() async {
    final data = await _send('GET', '/admissions/letters', staff: true);
    return [
      for (final row in data['letters'] as List)
        LetterToConfirm.fromJson((row as Map).cast<String, dynamic>()),
    ];
  }
}
