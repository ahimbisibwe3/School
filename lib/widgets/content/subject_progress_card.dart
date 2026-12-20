import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/subject.dart';
import '../../data/models/topic_progress.dart';
import '../../data/models/tutor_assignment.dart';
import '../../data/repositories/progress_repository.dart';
import '../../data/repositories/tutor_repository.dart';
import 'progress_dialog.dart';
import 'progress_row.dart';

/// Subject progress; editable for [tutorId] on covered topics.
class SubjectProgressCard extends StatefulWidget {
  final Subject subject;
  final String? tutorId;

  const SubjectProgressCard({super.key, required this.subject, this.tutorId});

  @override
  State<SubjectProgressCard> createState() => _SubjectProgressCardState();
}

class _SubjectProgressCardState extends State<SubjectProgressCard> {
  final _repository = ProgressRepository();
  late final Stream<List<TopicProgress>> _records =
      _repository.watchForSubject(widget.subject.id);
  late final Stream<List<TutorAssignment>>? _assignments =
      widget.tutorId == null
          ? null
          : TutorRepository().watchAssignmentsForTutor(widget.tutorId!);

  Future<void> _edit(String? topic, int current) async {
    final percent = await showDialog<int>(
      context: context,
      builder: (_) => ProgressDialog(
        title: topic ?? widget.subject.name,
        percent: current,
      ),
    );
    if (percent == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repository.setProgress(
        tutorId: widget.tutorId!,
        subjectId: widget.subject.id,
        topic: topic,
        percent: percent,
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TutorAssignment>>(
      stream: _assignments,
      builder: (context, assigned) {
        TutorAssignment? mine;
        for (final a in assigned.data ?? const <TutorAssignment>[]) {
          if (a.subjectId == widget.subject.id) mine = a;
        }
        return StreamBuilder<List<TopicProgress>>(
          stream: _records,
          builder: (context, snapshot) => _card(snapshot, mine),
        );
      },
    );
  }

  Widget _card(
    AsyncSnapshot<List<TopicProgress>> snapshot,
    TutorAssignment? mine,
  ) {
    if (snapshot.hasError) {
      return const ListTile(title: Text('Progress could not be loaded.'));
    }
    final records = snapshot.data;
    if (records == null) return const LinearProgressIndicator();

    final topics = widget.subject.topics;
    final total = subjectTotal(topics, records);
    // An undivided subject is one row, keyed by a null topic.
    final rows = topics.isEmpty ? <String?>[null] : <String?>[...topics];

    return ExpansionTile(
      title: Text('Progress: $total%'),
      subtitle: LinearProgressIndicator(value: total / 100),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final topic in rows)
                  ProgressRow(
                    name: topic ?? 'Whole subject',
                    percent: percentFor(records, topic),
                    onEdit: mine != null && mine.covers(topic)
                        ? () => _edit(topic, percentFor(records, topic))
                        : null,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
