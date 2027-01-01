// ignore_for_file: invalid_use_of_protected_member
part of 'tutor_marks_screen.dart';

extension _TutorMarksScreenStateSheet on _TutorMarksScreenState {
  CourseworkSheet get sheet => widget.sheet;

  bool _editable(String admission) =>
      (_saved[admission]?.status ?? MarkStatus.draft).tutorCanEdit;

  /// The numbers typed for one student; null if any box is invalid.
  Map<String, double>? _marksOf(String admission) {
    final out = <String, double>{};
    for (final c in sheet.components) {
      final text = _controllers[admission]![c.key]!.text.trim();
      if (text.isEmpty) continue;
      if (CourseworkSettings.errorFor(c, text) != null) return null;
      out[c.key] = double.parse(text);
    }
    return out;
  }

  Future<void> _save({required bool submit}) async {
    final messenger = ScaffoldMessenger.of(context);
    final toWrite = <String, Map<String, double>>{};
    var incomplete = 0;
    for (final s in sheet.roster) {
      if (!_editable(s.admissionNumber)) continue;
      final marks = _marksOf(s.admissionNumber);
      if (marks == null) {
        messenger.showSnackBar(SnackBar(
            content: Text('Check the marks for ${s.name}.')));
        return;
      }
      if (marks.isEmpty) continue;
      final complete = sheet.components.every((c) => marks.containsKey(c.key));
      if (submit && !complete) {
        incomplete++;
        continue;
      }
      toWrite[s.admissionNumber] = marks;
    }
    if (submit && incomplete > 0) {
      messenger.showSnackBar(SnackBar(
          content: Text('$incomplete student${incomplete == 1 ? ' has' : 's have'} '
              'marks missing. Complete them to submit.')));
      return;
    }
    if (toWrite.isEmpty) {
      messenger.showSnackBar(
          const SnackBar(content: Text('There are no marks to save.')));
      return;
    }
    if (submit && !await _confirmSubmit(toWrite.length)) return;
    setState(() => _busy = true);
    try {
      await _repo.saveMarks(sheet, toWrite, submit: submit, existing: _saved);
      messenger.showSnackBar(SnackBar(
          content: Text(submit
              ? 'Sent to the Registrar.'
              : 'Draft saved.')));
    } catch (e) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not save. Check your connection.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmSubmit(int count) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send to the Registrar?'),
        content: Text('$count student${count == 1 ? '' : 's'} will go to the '
            'Registrar. You can change them only if the Registrar sends them '
            'back.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send')),
        ],
      ),
    );
    return ok ?? false;
  }
}
