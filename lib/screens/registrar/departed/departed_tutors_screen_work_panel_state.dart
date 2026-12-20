part of 'departed_tutors_screen.dart';

class _WorkPanelState extends State<_WorkPanel> {
  late Future<DepartedWork> _work =
      widget.exits.loadDepartedWork(widget.tutor.id);

  @override
  Widget build(BuildContext context) {
    final tutor = widget.tutor;
    return FutureBuilder<DepartedWork>(
      future: _work,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              error is AppFailure ? error.message : 'Could not load.',
            ),
          );
        }
        final work = snapshot.data;
        if (work == null) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: AppLoadingIndicator(),
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Files: ${work.heldFiles} held, ${work.handedOverFiles} '
                'handed over',
              ),
              Text('Subjects assigned: ${work.assignments}'),
              Text('Discipline reports filed: ${work.reports}'),
              Text('Public posts (kept visible): ${work.posts}'),
              if (work.hasWorkToResolve)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Hand each held file to a replacement tutor of its '
                    'subject.',
                  ),
                ),
              // Held files first: they are the ones that need action.
              for (final f in ([
                ...work.files.where((f) => f.held),
                ...work.files.where((f) => !f.held),
              ]).take(20))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined, size: 20),
                  title: Text(f.name, maxLines: 1),
                  trailing: f.held
                      ? TextButton(
                          onPressed: () => _handOver(f),
                          child: const Text('Hand over'),
                        )
                      : const Text('Handed over'),
                ),
              if (work.files.length > 20)
                Text('and ${work.files.length - 20} more files'),
              const SizedBox(height: 12),
              if (tutor.isAuditReviewed)
                Text(
                  'Reviewed on '
                  '${DateFormat.yMMMd().format(tutor.auditReviewedAt!)}'
                  '${tutor.auditNote.isEmpty ? '' : ': ${tutor.auditNote}'}',
                )
              else
                FilledButton(
                  onPressed: widget.onSignOff,
                  child: const Text('Mark reviewed'),
                ),
            ],
          ),
        );
      },
    );
  }
}
