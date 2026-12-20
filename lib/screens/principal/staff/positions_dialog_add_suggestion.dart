// ignore_for_file: invalid_use_of_protected_member
part of 'positions_dialog.dart';

extension _PositionsDialogStateAddSuggestion on _PositionsDialogState {
  Future<void> _addSuggestion(String title) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.addPosition(title);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
