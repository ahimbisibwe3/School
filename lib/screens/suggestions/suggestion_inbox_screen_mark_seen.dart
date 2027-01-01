part of 'suggestion_inbox_screen.dart';

extension _SuggestionThreadScreenStateMarkSeen on _SuggestionThreadScreenState {
  // Opening an unread message marks it seen; the sender can then see that.
  void _markSeen(Suggestion s) {
    if (_marked || s.status != 'open') return;
    _marked = true;
    _api.setSuggestionStatus(s.id, 'seen').catchError((_) {});
  }

  Future<void> _status(String status) async {
    try {
      await _api.setSuggestionStatus(widget.id, status);
    } on AppFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
