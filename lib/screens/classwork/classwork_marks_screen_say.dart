// ignore_for_file: invalid_use_of_protected_member
part of 'classwork_marks_screen.dart';

extension _ClassworkMarksScreenStateSay on _ClassworkMarksScreenState {
  void _say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<bool> _send(Map<String, Object> body) async {
    setState(() => _busy = true);
    try {
      await _api.classworkChange({'id': widget.item['id'] as String, ...body});
      return true;
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The typed marks, or null when one of them is not a valid number.
  Map<String, num>? _marks() {
    final outOf = widget.item['outOf'] as num;
    final marks = <String, num>{};
    for (final e in _typed.entries) {
      if (e.value.trim().isEmpty) continue;
      final mark = num.tryParse(e.value.trim());
      if (mark == null || mark < 0 || mark > outOf) return null;
      marks[e.key] = mark;
    }
    return marks;
  }

  Future<bool> _save() async {
    final marks = _marks();
    if (marks == null) {
      _say('Marks must be from 0 to ${widget.item['outOf']}.');
      return false;
    }
    return _send({'action': 'marks', 'marks': marks});
  }

  Future<void> _publish() async {
    if (!await _save() || !mounted) return;
    if (await _send({'action': 'publish'}) && mounted) {
      setState(() => _published = true);
      _say('Published. Each student sees their own mark.');
    }
  }
}
