part of 'coursework_screen.dart';

extension _CourseworkScreenStateDirty on _CourseworkScreenState {
  bool get _dirty => _rows?.any((r) => r.isChanged) ?? false;

  /// After the frame, once no text field is still using the controllers.
  void _disposeRows(List<CourseworkRow>? rows) {
    if (rows == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final row in rows) {
        row.dispose();
      }
    });
  }

  void _clearRows() {
    _load++;
    _disposeRows(_rows);
    _rows = null;
    _error = null;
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

  Future<bool> _confirmDiscard() async =>
      !_dirty ||
      await _confirm(
        'Discard unsaved marks?',
        'Marks you typed have not been saved.',
        'Discard',
      );

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
