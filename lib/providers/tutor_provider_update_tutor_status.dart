// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'tutor_provider.dart';

extension TutorProviderUpdateTutorStatus on TutorProvider {
  /// Change another tutor's status.
  Future<void> updateTutorStatus({
    required String tutorId,
    required AccountStatus status,
  }) async {
    _isProcessing = true;
    _lastError = null;
    notifyListeners();
    try {
      await _repository.updateTutorStatus(tutorId: tutorId, status: status);
      // A suspended tutor loses their access code and devices.
      if (status != AccountStatus.active) unawaited(AccessCleanup.cancel(tutorId));
    } on AppFailure catch (e) {
      _lastError = e;
      rethrow;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }
}
