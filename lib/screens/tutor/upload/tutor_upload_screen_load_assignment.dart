// ignore_for_file: invalid_use_of_protected_member
part of 'tutor_upload_screen.dart';

extension _TutorUploadScreenStateLoadAssignment on _TutorUploadScreenState {
  Future<void> _loadAssignment() async {
    if (_assignmentRequested) return;
    final subject = _resolveSubject();
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (subject == null || uid == null) return;
    _assignmentRequested = true;
    try {
      final all = await TutorRepository().watchAssignmentsForTutor(uid).first;
      final mine = all.where((a) => a.subjectId == subject.id);
      if (mounted) setState(() => _assignment = mine.isEmpty ? null : mine.first);
    } catch (_) {
      // The upload still runs; the rules refuse a topic the tutor lacks.
    }
  }

  /// Topics this tutor may use.
  List<String> _topicChoices(Subject subject) {
    final assignment = _assignment;
    if (assignment == null || assignment.coversWholeSubject) {
      return subject.topics;
    }
    return [
      for (final t in subject.topics)
        if (assignment.topics.contains(t)) t,
    ];
  }

  /// Topic-limited tutors must pick one.
  bool _topicRequired(Subject subject) =>
      subject.topics.isNotEmpty &&
      _assignment != null &&
      !_assignment!.coversWholeSubject;
}
