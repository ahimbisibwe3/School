// ignore_for_file: invalid_use_of_protected_member
part of 'uhpab_screen.dart';

extension _UhpabScreenStateAdmissionNumber on _UhpabScreenState {
  String get _admissionNumber => widget.student.admissionNumber;

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      _say(done);
    } on AppFailure catch (e) {
      _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String message, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  List<PopupMenuEntry<String>> _menu(bool published) => [
        published
            ? const PopupMenuItem(value: 'recall', child: Text('Recall'))
            : const PopupMenuItem(value: 'publish', child: Text('Publish')),
        const PopupMenuItem(value: 'delete', child: Text('Delete')),
      ];
}
