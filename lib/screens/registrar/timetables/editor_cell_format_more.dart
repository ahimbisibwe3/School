part of 'timetable_editor_screen.dart';

extension _EditorCellFormatMore on _TimetableEditorScreenState {
  /// Each font is shown in its own face; the current one is ticked.
  Future<void> _pickFont() async {
    final current = _tt!.cell(_range.r1, _range.c1).font;
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Font'),
        children: [
          for (var i = 0; i < TimetableCell.fontLabels.length; i++)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(i),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      TimetableCell.fontLabels[i],
                      style: TextStyle(
                        fontFamily: TimetableCell.fontFamilies[i],
                        fontSize: 16,
                      ),
                    ),
                  ),
                  if (i == current) const Icon(Icons.check, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    _updateSelection((cell) => cell.copyWith(font: picked));
    _focus.requestFocus();
  }
}
