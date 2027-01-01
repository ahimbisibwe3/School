part of 'timetable_editor_screen.dart';

extension _EditorRowsColsMore on _TimetableEditorScreenState {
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
