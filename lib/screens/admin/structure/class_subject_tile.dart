import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/utils/class_catalogue.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_assignment.dart';

/// One subject of a class: tap it open to see its topics with their tutors,
/// then its tutors with their topics. Tutor names always show in full.
class ClassSubjectTile extends StatelessWidget {
  final Subject subject;
  final List<TutorAssignment> assignments;
  final Map<String, String> tutorNames;

  /// Rows the Registrar adds under the subject (actions); empty when read-only.
  final List<Widget> actions;

  /// The menu on one tutor's row; null when read-only.
  final Widget? Function(TutorAssignment)? trailingFor;

  /// Opens the topics sheet from the amber note; null when read-only.
  final VoidCallback? onAssignTopics;

  /// Edit and delete for the subject, beside its status; null when read-only.
  final Widget? menu;

  /// The menu on one topic's row; null when read-only.
  final Widget? Function(String topic)? topicTrailingFor;

  const ClassSubjectTile({
    super.key,
    required this.subject,
    required this.assignments,
    required this.tutorNames,
    this.actions = const [],
    this.trailingFor,
    this.onAssignTopics,
    this.menu,
    this.topicTrailingFor,
  });

  String _name(TutorAssignment a) => tutorNames[a.tutorId] ?? 'Unknown tutor';

  @override
  Widget build(BuildContext context) {
    final check =
        checkSubject(topics: subject.topics, assignments: assignments);
    final topicCount = subject.topics.length;
    return ExpansionTile(
      title: Text(subject.name),
      subtitle: Text(
        '${assignments.length} tutor${assignments.length == 1 ? '' : 's'}'
        '${topicCount == 0 ? '' : ' · $topicCount topic${topicCount == 1 ? '' : 's'}'}'
        '${subject.practical ? ' · Practical' : ''}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [_chip(check), if (menu != null) menu!],
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (check.issues.contains(SubjectIssue.noTutor))
          const _Note('No tutor yet.'),
        if (check.issues.contains(SubjectIssue.wholeSubjectShared))
          _Note(
            'Several tutors, and one still holds the whole subject. '
            'Share the topics between them.',
            action: onAssignTopics == null
                ? null
                : TextButton(
                    onPressed: onAssignTopics,
                    child: const Text('Assign topics'),
                  ),
          ),
        if (subject.topics.isNotEmpty) ...[
          const _Label('Topics'),
          for (final topic in subject.topics) _topicRow(topic),
        ],
        const _Label('Tutors'),
        if (assignments.isEmpty) const Text('None assigned.'),
        for (final a in assignments)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: const AppIcon(AppIcons.businessman),
            title: Text(_name(a)),
            subtitle: Text(
              a.coversWholeSubject ? 'Whole subject' : a.topics.join(', '),
            ),
            trailing: trailingFor?.call(a),
          ),
        ...actions,
      ],
    );
  }

  Widget _topicRow(String topic) {
    final names = [
      for (final a in assignments)
        if (a.covers(topic)) _name(a),
    ];
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(
        names.isEmpty ? Icons.warning_amber : Icons.check_circle_outline,
        color: names.isEmpty ? Colors.amber : null,
      ),
      title: Text(topic),
      subtitle: Text(names.isEmpty ? 'No tutor yet' : names.join(', ')),
      trailing: topicTrailingFor?.call(topic),
    );
  }

  Widget _chip(SubjectCheck check) {
    if (check.isComplete) {
      return Chip(
        visualDensity: VisualDensity.compact,
        backgroundColor: Colors.green.withValues(alpha: 0.2),
        side: const BorderSide(color: Colors.green),
        label: const Text('Complete'),
      );
    }
    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: Colors.amber.withValues(alpha: 0.2),
      side: const BorderSide(color: Colors.amber),
      label: Text(
        check.issues.contains(SubjectIssue.noTutor) ? 'No tutor' : 'To fix',
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 2),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge),
      );
}

class _Note extends StatelessWidget {
  final String text;
  final Widget? action;
  const _Note(this.text, {this.action});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.amber),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(text), if (action != null) action!],
        ),
      );
}
