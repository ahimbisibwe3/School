import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_account.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../../data/repositories/tutor_repository.dart';

/// Who teaches one subject, with the Registrar's way to change it.
class SubjectTutors extends StatefulWidget {
  final Subject subject;
  const SubjectTutors({super.key, required this.subject});

  @override
  State<SubjectTutors> createState() => _SubjectTutorsState();
}

class _SubjectTutorsState extends State<SubjectTutors> {
  final _repository = TutorRepository();
  late final _tutors = _repository.watchAllTutors().asBroadcastStream();
  late final _assignments =
      _repository.watchForSubject(widget.subject.id).asBroadcastStream();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TutorAccount>>(
      stream: _tutors,
      builder: (context, tutorSnap) => StreamBuilder<List<TutorAssignment>>(
        stream: _assignments,
        builder: (context, snap) {
          final tutors = tutorSnap.data;
          final assigned = snap.data;
          if (tutors == null || assigned == null) {
            return const SizedBox.shrink();
          }
          final names = {for (final t in tutors) t.id: t.name};
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final a in assigned)
                  InputChip(
                    label: Text(
                      '${names[a.tutorId] ?? 'Unknown tutor'}'
                      '${a.topics.isEmpty ? '' : ' (${a.topics.join(', ')})'}',
                    ),
                    onDeleted: () =>
                        _run(() => _repository.removeAssignment(a.id)),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.person_add),
                  label: const Text('Assign tutor'),
                  onPressed: () => _assign([
                    for (final t in tutors)
                      if (t.isActive && !assigned.any((a) => a.tutorId == t.id))
                        t,
                  ]),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _assign(List<TutorAccount> free) async {
    final topics = <String>{};
    final tutorId = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => SimpleDialog(
          title: Text('Tutor for ${widget.subject.name}'),
          children: [
            if (widget.subject.topics.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Wrap(
                  spacing: 8,
                  children: [
                    const Text('Pick topics, or none for the whole subject.'),
                    for (final t in widget.subject.topics)
                      FilterChip(
                        label: Text(t),
                        selected: topics.contains(t),
                        onSelected: (on) => setLocal(() {
                          on ? topics.add(t) : topics.remove(t);
                        }),
                      ),
                  ],
                ),
              ),
            if (free.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No other active tutors.'),
              ),
            for (final t in free)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, t.id),
                child: Text(t.name),
              ),
          ],
        ),
      ),
    );
    if (tutorId == null) return;
    await _run(
      () => _repository.assignTutorToSubject(
        tutorId: tutorId,
        subjectId: widget.subject.id,
        topics: [
          for (final t in widget.subject.topics)
            if (topics.contains(t)) t,
        ],
      ),
    );
  }

  Future<void> _run(Future<Object?> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
