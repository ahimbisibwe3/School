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

  /// The menu on a row number or column letter, as in a spreadsheet.
  Future<void> _headerMenu({required bool row, required Offset at}) async {
    final range = _range;
    final many = row ? range.rowCount > 1 : range.colCount > 1;
    final noun = row ? (many ? 'rows' : 'row') : (many ? 'columns' : 'column');
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(at.dx, at.dy, at.dx, at.dy),
      items: [
        PopupMenuItem(
          value: 'before',
          child: Text(row ? 'Insert row above' : 'Insert column left'),
        ),
        PopupMenuItem(
          value: 'after',
          child: Text(row ? 'Insert row below' : 'Insert column right'),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'delete', child: Text('Delete $noun')),
      ],
    );
    if (choice == null || !mounted) return;
    _runStructure(row: row, action: choice);
  }

  void _runStructure({required bool row, required String action}) {
    switch (action) {
      case 'before':
        row ? _insertRow(below: false) : _insertCol(right: false);
      case 'after':
        row ? _insertRow(below: true) : _insertCol(right: true);
      case 'delete':
        row ? _deleteRows() : _deleteCols();
    }
    _focus.requestFocus();
  }

  /// The same actions from the menu at the top, for the current selection.
  Future<void> _structureDialog() async {
    final picked = await showDialog<(bool, String)>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Rows and columns'),
        children: [
          for (final (label, row, action) in const [
            ('Insert row above', true, 'before'),
            ('Insert row below', true, 'after'),
            ('Delete selected rows', true, 'delete'),
            ('Insert column left', false, 'before'),
            ('Insert column right', false, 'after'),
            ('Delete selected columns', false, 'delete'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop((row, action)),
              child: Text(label),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    _runStructure(row: picked.$1, action: picked.$2);
  }
}
