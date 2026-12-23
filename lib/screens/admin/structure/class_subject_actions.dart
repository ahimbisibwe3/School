import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/tutor_topic_plan.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_account.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import 'name_dialog.dart';

/// What the Registrar does to one subject's tutors and topics. Every change
/// goes through the repository, so it meets the same approval step as before.
class SubjectActions {
  final BuildContext context;
  final Subject subject;
  final List<TutorAssignment> assignments;
  final List<TutorAccount> tutors;
  final List<Subject> allSubjects;
  final _repository = TutorRepository();
  final _structure = StructureRepository();

  SubjectActions({
    required this.context,
    required this.subject,
    required this.assignments,
    required this.tutors,
    required this.allSubjects,
  });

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
    }, 'Topics saved.');
  }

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
