import '../../data/repositories/tutor_repository.dart';

/// Whether a tutor may act on a subject. Separate so ContentRepository need not
/// depend on TutorRepository.
class TutorAuthorizationChecker {
  final TutorRepository _tutorRepository;

  TutorAuthorizationChecker({TutorRepository? tutorRepository})
      : _tutorRepository = tutorRepository ?? TutorRepository();

  /// True if the tutor is assigned to the subject.
  Future<bool> isTutorAssignedToSubject({
    required String tutorId,
    required String subjectId,
  }) async {
    final assignedSubjects =
        await _tutorRepository.getAssignedSubjects(tutorId);
    return assignedSubjects.any((s) => s.id == subjectId);
  }
}
