// ignore_for_file: invalid_use_of_protected_member

part of 'timetable_editor_screen.dart';

extension _EditorRowsCols on _TimetableEditorScreenState {
  void _insertRow({required bool below}) {
    final tt = _tt!;
    if (tt.rows >= Timetable.maxRows) {
      _snack('A timetable can have up to ${Timetable.maxRows} rows.');
      return;
    }
    final at = below ? _range.r2 + 1 : _range.r1;
    _apply(tt.insertRow(at));
    setState(() {
      _anchorR = at;
      _focusR = at;
    });
  }

  void _insertCol({required bool right}) {
    final tt = _tt!;
    if (tt.cols >= Timetable.maxCols) {
      _snack('A timetable can have up to ${Timetable.maxCols} columns.');
      return;
    }
    final at = right ? _range.c2 + 1 : _range.c1;
    _apply(tt.insertCol(at));
    setState(() {
      _anchorC = at;
      _focusC = at;
    });
  }

  void _deleteRows() {
    var next = _tt!;
    final range = _range;
    if (range.rowCount >= next.rows) {
      _snack('A timetable needs at least one row.');
      return;
    }
    for (var r = range.r2; r >= range.r1; r--) {
      next = next.deleteRow(r);
    }
    _apply(next);
  }

  void _deleteCols() {
    var next = _tt!;
    final range = _range;
    if (range.colCount >= next.cols) {
      _snack('A timetable needs at least one column.');
      return;
    }
    for (var c = range.c2; c >= range.c1; c--) {
      next = next.deleteCol(c);
    }
    _apply(next);
  }

  void _resizeCols(int delta) {
    var next = _tt!;
    final range = _range;
    for (var c = range.c1; c <= range.c2; c++) {
      next = next.withColWidth(c, next.colWidths[c] + delta);
    }
    _apply(next);
  }
}
