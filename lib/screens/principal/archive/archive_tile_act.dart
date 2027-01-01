part of 'archive_tile.dart';

extension ArchiveTileAct on ArchiveTile {
  Future<void> _act(BuildContext context, String choice) async {
    final messenger = ScaffoldMessenger.of(context);
    final String title;
    final String body;
    final Future<void> Function() action;
    final String done;
    switch (choice) {
      case 'reinstate':
        title = 'Reinstate $name?';
        body = 'They can sign in again as a new person: earlier assignments '
            'and files are not given back.';
        action = onReinstate!;
        done = '$name reinstated.';
      case 'clear':
        title = 'Clear $name from the Archive?';
        body = 'The record is removed for good. This cannot be undone.';
        action = onClear;
        done = 'Record cleared.';
      default:
        title = 'Hold the files of $name?';
        body = 'Files still in their name pass to the school.';
        action = onHoldFiles!;
        done = 'Files held by the school.';
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
