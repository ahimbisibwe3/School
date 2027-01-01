// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'timetable_editor_screen.dart';

extension _EditorHistory on _TimetableEditorScreenState {
  Future<void> _load() async {
    setState(() {
      _loadError = null;
      _tt = null;
    });
    try {
      final tt = await _repository.get(widget.timetableId);
      if (!mounted) return;
      if (tt == null) {
        setState(() =>
            _loadError = const UnknownFailure('This timetable no longer exists.'));
      } else {
        setState(() => _tt = tt);
      }
    } catch (e) {
      if (mounted) setState(() => _loadError = UnknownFailure(e.toString()));
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _apply(Timetable next) {
    final current = _tt;
    if (current == null) return;
    setState(() {
      _undo.add(current);
      if (_undo.length > _TimetableEditorScreenState._undoLimit) _undo.removeAt(0);
      _redo.clear();
      _tt = next;
      _dirty = true;
      _clampSelection();
    });
  }

  void _undoAction() {
    if (_undo.isEmpty || _tt == null) return;
    setState(() {
      _redo.add(_tt!);
      _tt = _undo.removeLast();
      _dirty = true;
      _clampSelection();
    });
  }

  void _redoAction() {
    if (_redo.isEmpty || _tt == null) return;
    setState(() {
      _undo.add(_tt!);
      _tt = _redo.removeLast();
      _dirty = true;
      _clampSelection();
    });
  }
}
