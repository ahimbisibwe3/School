part of 'class_screen.dart';

extension _ClassScreenStateSubjectTile on _ClassScreenState {
  Widget _subjectTile(
    Subject s,
    List<Subject> subjects,
    List<TutorAssignment> assignments,
    List<TutorAccount> tutors,
    Map<String, String> names,
    bool canAssign,
    bool canEdit,
    bool isRegistrar,
  ) {
    final mine = [
      for (final a in assignments)
        if (a.subjectId == s.id) a,
    ];
    final act = canAssign || canEdit
        ? SubjectActions(
            context: context,
            subject: s,
            assignments: mine,
            tutors: tutors,
            allSubjects: subjects,
          )
        : null;
    return ClassSubjectTile(
      key: ValueKey(s.id),
      subject: s,
      assignments: mine,
      tutorNames: names,
      onAssignTopics: canAssign ? act?.pickTutorForTopics : null,
      menu: act == null || !canEdit
          ? null
          : PopupMenuButton<String>(
              tooltip: 'Subject',
              onSelected: (v) =>
                  v == 'rename' ? act.renameSubject() : act.deleteSubject(),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'rename', child: Text('Rename')),
                if (isRegistrar)
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
      topicTrailingFor: act == null || !canEdit
          ? null
          : (topic) => PopupMenuButton<String>(
                tooltip: 'Topic',
                onSelected: (v) => v == 'rename'
                    ? act.renameTopic(topic)
                    : act.removeTopic(topic),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(value: 'remove', child: Text('Remove')),
                ],
              ),
      trailingFor: act == null || !canAssign
          ? null
          : (a) => PopupMenuButton<String>(
                tooltip: 'Tutor',
                onSelected: (v) => switch (v) {
                  'topics' => act.assignTopics(a),
                  'replace' => act.replaceTutor(a),
                  _ => act.removeTutor(a),
                },
                itemBuilder: (_) => [
                  if (s.topics.isNotEmpty)
                    const PopupMenuItem(
                      value: 'topics',
                      child: Text('Change topics'),
                    ),
                  const PopupMenuItem(
                    value: 'replace',
                    child: Text('Replace tutor'),
                  ),
                  const PopupMenuItem(value: 'remove', child: Text('Remove')),
                ],
              ),
      actions: act == null
          ? const []
          : [
              Wrap(
                spacing: 8,
 runSpacing: 8,
                children: [
                  if (canEdit)
                    TextButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Add topic'),
                      onPressed: act.addTopic,
                    ),
                  if (canAssign)
                    TextButton.icon(
                      icon: const AppIcon(AppIcons.teacherAdd),
                      label: const Text('Assign tutor'),
                      onPressed: act.assignTutor,
                    ),
                  if (canAssign && act.previousStage != null)
                    TextButton.icon(
                      icon: const Icon(Icons.content_copy),
                      label: Text(
                        'Same tutors as ${act.previousStage!.name}',
                      ),
                      onPressed: act.copyFromPrevious,
                    ),
                ],
              ),
            ],
    );
  }
}
