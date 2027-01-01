// ignore_for_file: invalid_use_of_protected_member
part of 'subject_classwork_screen.dart';

extension _SubjectClassworkScreenStateLoad on _SubjectClassworkScreenState {
  Future<Map<String, dynamic>> _load() =>
      _api.classworkForSubject(widget.subjectId);

  void _reload() {
    if (!mounted) return;
    setState(() {
      _data = _load();
    });
  }

  Future<void> _create() async {
    // Starts from the subject's latest classwork; both boxes can be changed.
    var start = (title: '', outOf: '');
    try {
      final data = await _data;
      start = nextClassworkDefaults(
        (data['items'] as List).cast<Map<String, dynamic>>(),
      );
    } catch (_) {
      // The list could not be read: the boxes start empty.
    }
    if (!mounted) return;
    final titleBox = TextEditingController(text: start.title);
    final outOfBox = TextEditingController(text: start.outOf);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New classwork'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleBox,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: outOfBox,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Marked out of'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Notify class'),
          ),
        ],
      ),
    );
    final title = titleBox.text;
    final outOf = outOfBox.text;
    titleBox.dispose();
    outOfBox.dispose();
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await _api.classworkChange({
        'action': 'create',
        'subjectId': widget.subjectId,
        'title': title,
        'outOf': int.tryParse(outOf.trim()) ?? 0,
      });
      if (result['pushFailed'] == true) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Saved. The phone alert could not be sent.'),
          ),
        );
      }
      _reload();
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
