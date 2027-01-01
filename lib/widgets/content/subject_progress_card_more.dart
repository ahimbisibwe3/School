part of 'subject_progress_card.dart';

extension _SubjectProgressCardStateMore on _SubjectProgressCardState {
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
