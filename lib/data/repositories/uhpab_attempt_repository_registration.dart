part of 'uhpab_attempt_repository.dart';

extension UhpabAttemptRepositoryRegistration on UhpabAttemptRepository {
  /// Replaces the registration of the semester named in [registration].
  Future<void> saveRegistration(
    String admissionNumber,
    UhpabRegistration registration,
  ) async {
    await UhpabAttemptRepository._gate.hold(
      PendingType.uhpabRegistrationSave,
      target: 'uhpab_registration',
      summary: '${PendingType.uhpabRegistrationSave.label}: '
          '${registration.papers.length} paper(s) for $admissionNumber, '
          'semester ${registration.semesterKey}',
      payload: () => {
        'admissionNumber': admissionNumber,
        'registration': registration.toMap(),
      },
    );
    await _write((uid) => _registrations(admissionNumber)
            .doc(registration.semesterKey)
            .set({
          'admissionNumber': admissionNumber,
          ...registration.toMap(),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        }));
  }
}
