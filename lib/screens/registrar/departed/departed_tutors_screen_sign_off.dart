part of 'departed_tutors_screen.dart';

extension _DepartedTutorsScreenStateSignOff on _DepartedTutorsScreenState {
  Future<void> _signOff(TutorAccount tutor) async {
    final messenger = ScaffoldMessenger.of(context);
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Sign off ${tutor.name}?'),
        content: TextField(
          controller: note,
          maxLength: 500,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Note (optional)',
            hintText: 'What you checked',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Mark reviewed'),
          ),
        ],
      ),
    );
    final text = note.text;
    note.dispose();
    if (ok != true) return;
    try {
      await _exits.markAuditReviewed(tutor.id, text);
      messenger.showSnackBar(
        SnackBar(content: Text('${tutor.name} marked as reviewed.')),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Widget _tutorsList() => StreamBuilder<List<TutorAccount>>(
        stream: _tutors,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }
          final all = snapshot.data;
          if (all == null) return const AppLoadingIndicator();
          // Not yet reviewed first, then the most recent departure.
          final gone = [
            for (final t in all)
              if (t.status == AccountStatus.terminated) t,
          ]..sort((a, b) {
              if (a.isAuditReviewed != b.isAuditReviewed) {
                return a.isAuditReviewed ? 1 : -1;
              }
              final x = a.termination?.at ?? DateTime(0);
              final y = b.termination?.at ?? DateTime(0);
              return y.compareTo(x);
            });
          if (gone.isEmpty) {
            return const AppEmptyState(
              icon: Icons.fact_check_outlined,
              title: 'No departed tutors',
              message:
                  'Tutors who resign or are terminated appear here until you '
                  'sign off.',
            );
          }
          return ListView(
            children: [
              for (final t in gone)
                _DepartedTile(
                  tutor: t,
                  exits: _exits,
                  onSignOff: () => _signOff(t),
                ),
            ],
          );
        },
      );
}
