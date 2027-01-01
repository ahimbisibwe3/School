part of 'class_subject_actions.dart';

extension SubjectActionsAssignTopics on SubjectActions {
  /// The sheet of tick boxes: which topics this tutor takes, and who holds
  /// each one now.
  Future<void> assignTopics(TutorAssignment assignment) async {
    final picked = {...assignment.topics};
    final saved = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setLocal) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text('Topics for ${_name(assignment.tutorId)}'),
                subtitle: Text(subject.name),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final topic in subject.topics)
                      CheckboxListTile(
                        value: picked.contains(topic),
                        title: Text(topic),
                        subtitle: Text(_heldBy(topic, assignment.tutorId)),
                        onChanged: (on) => setLocal(() {
                          on == true ? picked.add(topic) : picked.remove(topic);
                        }),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Skip for now'),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () => Navigator.pop(c, [
                        for (final t in subject.topics)
                          if (picked.contains(t)) t,
                      ]),
                      child: const Text('Save topics'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == null) return;
    final others = topicsLeftToWholeSubjectHolders(
      allTopics: subject.topics,
      assignments: assignments,
      tutorId: assignment.tutorId,
      picked: saved,
    );
    await _run(() async {
      await _repository.setAssignmentTopics(assignment, saved);
      for (final a in assignments) {
        final rest = others[a.id];
        if (rest != null) await _repository.setAssignmentTopics(a, rest);
      }
      return null;
    }, 'Topics saved.');
  }
}
