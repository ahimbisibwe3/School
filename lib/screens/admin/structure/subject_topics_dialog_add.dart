// ignore_for_file: invalid_use_of_protected_member
part of 'subject_topics_dialog.dart';

extension _SubjectTopicsDialogStateAdd on _SubjectTopicsDialogState {
  void _add() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (_topics.contains(text)) {
      setState(() => _error = 'That topic is already in the list.');
      return;
    }
    if (_topics.length >= SubjectTopicsDialog.maxTopics) {
      setState(() => _error =
          'A subject can have at most ${SubjectTopicsDialog.maxTopics} topics.');
      return;
    }
    setState(() {
      _topics.add(text);
      _controller.clear();
      _error = null;
    });
  }
}
