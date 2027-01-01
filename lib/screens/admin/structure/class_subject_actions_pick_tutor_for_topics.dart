part of 'class_subject_actions.dart';

extension SubjectActionsPickTutorForTopics on SubjectActions {
  /// From the amber note: choose whose topics to set, then the sheet.
  Future<void> pickTutorForTopics() async {
    final chosen = await showDialog<TutorAssignment>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Whose topics?'),
        children: [
          for (final a in assignments)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, a),
              child: Text(_name(a.tutorId)),
            ),
        ],
      ),
    );
    if (chosen != null && context.mounted) await assignTopics(chosen);
  }

  String _heldBy(String topic, String exceptTutorId) {
    final names = [
      for (final a in assignments)
        if (a.tutorId != exceptTutorId && a.covers(topic)) _name(a.tutorId),
    ];
    return names.isEmpty ? 'No tutor yet' : 'Now with ${names.join(', ')}';
  }

  /// Swap the tutor, keeping his topics.
  Future<void> replaceTutor(TutorAssignment assignment) async {
    final free = _free;
    final tutor = await showDialog<TutorAccount>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text('Replace ${_name(assignment.tutorId)}'),
        children: [
          if (free.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('No other active tutors.'),
            ),
          for (final t in free)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, t),
              child: Text(t.name),
            ),
        ],
      ),
    );
    if (tutor == null) return;
    await _run(
      () => _repository.replaceTutor(assignment, tutor.id),
      '${_name(assignment.tutorId)} replaced by ${tutor.name}.',
    );
  }

  Future<void> removeTutor(TutorAssignment assignment) => _run(
        () => _repository.removeAssignment(assignment.id),
        '${_name(assignment.tutorId)} removed from ${subject.name}.',
      );

  /// The subject one stage earlier, if this one repeats it.
  Subject? get previousStage => previousStageOf(subject, allSubjects);

  Future<void> copyFromPrevious() async {
    final from = previousStage;
    if (from == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final n = await _repository.copyTutors(from, subject);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            n == 0
                ? 'No tutors to copy from ${from.name}.'
                : 'Copied $n tutor${n == 1 ? '' : 's'} from ${from.name}.',
          ),
        ),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}
