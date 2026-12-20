// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
part of 'tutor_provider.dart';

extension TutorProviderLastError on TutorProvider {
  AppFailure? get lastError => _lastError;

  bool get isProcessing => _isProcessing;

  // --- Tutor ---

  /// Own assignments; empty = "Not yet assigned".
  Stream<List<TutorAssignment>> watchOwnAssignments(String tutorId) {
    return _repository.watchAssignmentsForTutor(tutorId);
  }

  Future<List<Subject>> getOwnAssignedSubjects(String tutorId) {
    return _repository.getAssignedSubjects(tutorId);
  }

  /// Self-termination.
  Future<void> selfTerminate(String tutorId) async {
    _isProcessing = true;
    _lastError = null;
    notifyListeners();
    try {
      await _repository.selfTerminate(tutorId);
    } on AppFailure catch (e) {
      _lastError = e;
      rethrow;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  // --- Management ---

  Stream<List<TutorAccount>> watchAllTutors() => _repository.watchAllTutors();

  /// Registrar assigns another tutor.
  Future<void> assignTutorToSubject({
    required String tutorId,
    required String subjectId,
    List<String> topics = const [],
  }) async {
    _isProcessing = true;
    _lastError = null;
    notifyListeners();
    try {
      await _repository.assignTutorToSubject(
        tutorId: tutorId,
        subjectId: subjectId,
        topics: topics,
      );
    } on AppFailure catch (e) {
      _lastError = e;
      rethrow;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  Future<void> removeAssignment(String assignmentId) async {
    _isProcessing = true;
    notifyListeners();
    try {
      await _repository.removeAssignment(assignmentId);
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// Approve a pending tutor (Principal level).
  Future<void> approveTutor(String tutorId) =>
      updateTutorStatus(tutorId: tutorId, status: AccountStatus.active);

  /// Reject a pending tutor: the record is removed.
  Future<void> rejectTutor(String tutorId) async {
    _isProcessing = true;
    _lastError = null;
    notifyListeners();
    try {
      await _repository.rejectTutor(tutorId);
    } on AppFailure catch (e) {
      _lastError = e;
      rethrow;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }
}
