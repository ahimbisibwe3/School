part of 'coursework_screen.dart';

extension _CourseworkActionsHistory on _CourseworkScreenState {
  /// Sends a tutor's marks back with a note.
  Future<void> _sendBack(CourseworkRow row) async {
    final tutor = row.tutor;
    if (tutor == null) return;
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Send ${row.name} back to the tutor?'),
        content: TextField(
          controller: controller,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'What to check'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () {
                if (controller.text.trim().length >= 3) {
                  Navigator.pop(ctx, controller.text.trim());
                }
              },
              child: const Text('Send back')),
        ],
      ),
    );
    controller.dispose();
    if (note == null || !mounted) return;
    try {
      await _sheets.sendBack(tutor, note);
      await _tellTutor(row, tutor, note);
      if (mounted) {
        _say('Sent back. The tutor can change the marks and send them again.');
        _loadClass(_subject!);
      }
    } catch (_) {
      if (mounted) _say('Could not send back. Check your connection.');
    }
  }

  /// The corrections made to a student's tutor marks, with the reason.
  Future<void> _showEdits(CourseworkRow row) async {
    final tutor = _tutorAll[row.admissionNumber];
    if (tutor == null) return;
    List<MarkEdit> edits;
    try {
      edits = await _sheets.editsFor(tutor);
    } catch (_) {
      if (mounted) _say('Could not load the corrections.');
      return;
    }
    if (!mounted) return;
    String show(Map<String, double> m) => row.parts
        .where((p) => m.containsKey(p.key))
        .map((p) => '${p.label} ${CourseworkMarks.format(m[p.key]!)}')
        .join(', ');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Corrections: ${row.name}'),
        content: SingleChildScrollView(
          child: edits.isEmpty
              ? const Text('The tutor\'s marks were not changed.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in edits)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text('${e.at == null ? '' : '${e.at!.toLocal().toString().substring(0, 16)}\n'}'
                            'Was: ${show(e.before)}\nNow: ${show(e.after)}\n'
                            'Reason: ${e.reason}'),
                      ),
                  ],
                ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }
}
