part of 'timetable_editor_screen.dart';

extension _EditorKeyboard on _TimetableEditorScreenState {
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (_tt == null) return KeyEventResult.ignored;

    final keyboard = HardwareKeyboard.instance;
    final ctrl = keyboard.isControlPressed || keyboard.isMetaPressed;
    final shift = keyboard.isShiftPressed;
    final key = event.logicalKey;

    if (ctrl) {
      if (key == LogicalKeyboardKey.keyZ) {
        shift ? _redoAction() : _undoAction();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyY) {
        _redoAction();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyS) {
        _save();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyB) {
        final on = !_allBold;
        _updateSelection((c) => c.copyWith(bold: on));
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyI) {
        final on = !_allItalic;
        _updateSelection((c) => c.copyWith(italic: on));
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      _moveSelection(-1, 0, extend: shift);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      _moveSelection(1, 0, extend: shift);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _moveSelection(0, -1, extend: shift);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _moveSelection(0, 1, extend: shift);
    } else if (key == LogicalKeyboardKey.delete ||
        key == LogicalKeyboardKey.backspace) {
      _clearText();
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.f2) {
      _editText();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }
}
