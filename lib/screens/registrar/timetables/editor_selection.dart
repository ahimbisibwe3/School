// ignore_for_file: invalid_use_of_protected_member

part of 'timetable_editor_screen.dart';

extension _EditorSelection on _TimetableEditorScreenState {
  void _clampSelection() {
    final tt = _tt;
    if (tt == null) return;
    _anchorR = _anchorR.clamp(0, tt.rows - 1);
    _focusR = _focusR.clamp(0, tt.rows - 1);
    _anchorC = _anchorC.clamp(0, tt.cols - 1);
    _focusC = _focusC.clamp(0, tt.cols - 1);
  }

  void _onCellTap(int r, int c) {
    final wasRangeMode = _rangeMode;
    final alreadySelected = _range.isSingle && _anchorR == r && _anchorC == c;
    setState(() {
      if (_rangeMode) {
        _focusR = r;
        _focusC = c;
        _rangeMode = false;
      } else {
        _anchorR = r;
        _anchorC = c;
        _focusR = r;
        _focusC = c;
      }
    });
    _focus.requestFocus();
    // A second tap on the selected box starts typing.
    if (alreadySelected && !wasRangeMode) _editText();
  }

  void _selectRow(int r) {
    setState(() {
      _anchorR = r;
      _focusR = r;
      _anchorC = 0;
      _focusC = _tt!.cols - 1;
    });
    _focus.requestFocus();
  }

  void _selectCol(int c) {
    setState(() {
      _anchorC = c;
      _focusC = c;
      _anchorR = 0;
      _focusR = _tt!.rows - 1;
    });
    _focus.requestFocus();
  }

  void _moveSelection(int dr, int dc, {required bool extend}) {
    final tt = _tt!;
    setState(() {
      _focusR = (_focusR + dr).clamp(0, tt.rows - 1);
      _focusC = (_focusC + dc).clamp(0, tt.cols - 1);
      if (!extend) {
        _anchorR = _focusR;
        _anchorC = _focusC;
      }
    });
  }

  void _updateSelection(TimetableCell Function(TimetableCell) change) {
    var next = _tt!;
    final range = _range;
    for (var r = range.r1; r <= range.r2; r++) {
      for (var c = range.c1; c <= range.c2; c++) {
        next = next.withCell(r, c, change(next.cell(r, c)));
      }
    }
    _apply(next);
  }

  bool get _allBold {
    final range = _range;
    for (var r = range.r1; r <= range.r2; r++) {
      for (var c = range.c1; c <= range.c2; c++) {
        if (!_tt!.cell(r, c).bold) return false;
      }
    }
    return true;
  }

  bool get _allItalic {
    final range = _range;
    for (var r = range.r1; r <= range.r2; r++) {
      for (var c = range.c1; c <= range.c2; c++) {
        if (!_tt!.cell(r, c).italic) return false;
      }
    }
    return true;
  }
}
