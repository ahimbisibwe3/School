part of 'class_subject_actions.dart';

extension SubjectActionsAskName on SubjectActions {
  Future<String?> _askName(String current) => showDialog<String>(
        context: context,
        builder: (_) => NameDialog(current),
      );

  Future<void> renameSubject() async {
    final name = await _askName(subject.name);
    if (name == null || name == subject.name) return;
    await _run(() => _structure.renameSubject(subject.id, name));
  }

  /// Confirms, then moves the subject to Trash (the Registrar only).
  Future<void> deleteSubject() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this subject?'),
        content: Text(
          '"${subject.name}" (Year ${subject.year}, Semester '
          '${subject.semester}) will be removed. Any content or tutor '
          'assignments already linked to it will NOT be cleaned up '
          'automatically. It goes to Trash, where you can restore it until '
          'the semester ends.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() => _structure.deleteSubject(subject.id));
  }

  Future<void> addTopic() async {
    final name = (await _askName(''))?.trim();
    if (name == null || name.isEmpty) return;
    await _run(() => _structure.setTopics(subject.id, [...subject.topics, name]));
  }

  Future<void> renameTopic(String topic) async {
    final name = (await _askName(topic))?.trim();
    if (name == null || name.isEmpty || name == topic) return;
    await _run(
      () => _structure.setTopics(subject.id, [
        for (final t in subject.topics) t == topic ? name : t,
      ]),
    );
  }

  Future<void> removeTopic(String topic) => _run(
        () => _structure.setTopics(subject.id, [
          for (final t in subject.topics)
            if (t != topic) t,
        ]),
      );
}
