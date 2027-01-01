part of 'class_subject_actions.dart';

extension SubjectActionsName on SubjectActions {
  String _name(String tutorId) {
    for (final t in tutors) {
      if (t.id == tutorId) return t.name;
    }
    return 'Unknown tutor';
  }

  Future<void> _run(Future<Object?> Function() action, [String? done]) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      // Sent for approval is reported by its own message.
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  /// Active tutors not already on the subject.
  List<TutorAccount> get _free => [
        for (final t in tutors)
          if (t.isActive && !assignments.any((a) => a.tutorId == t.id)) t,
      ];

  /// Add a tutor. With topics on the subject and a tutor already holding the
  /// whole of it, the topics sheet opens straight away; skipping it leaves the
  /// subject flagged.
  Future<void> assignTutor() async {
    final free = _free;
    if (free.isEmpty) {
      _say('No other active tutors.');
      return;
    }
    final tutor = await showDialog<TutorAccount>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text('Tutor for ${subject.name}'),
        children: [
          for (final t in free)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, t),
              child: Text(t.name),
            ),
        ],
      ),
    );
    if (tutor == null || !context.mounted) return;
    final shares =
        subject.topics.isNotEmpty && assignments.any((a) => a.coversWholeSubject);
    await _run(
      () => _repository.assignTutorToSubject(
        tutorId: tutor.id,
        subjectId: subject.id,
        topics: const [],
      ),
    );
    if (shares && context.mounted) {
      await assignTopics(
        TutorAssignment(
          id: '${tutor.id}_${subject.id}',
          tutorId: tutor.id,
          subjectId: subject.id,
          assignedAt: DateTime.now(),
        ),
      );
    }
  }
}
