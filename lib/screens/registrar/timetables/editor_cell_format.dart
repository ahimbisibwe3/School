part of 'timetable_editor_screen.dart';

extension _EditorCellFormat on _TimetableEditorScreenState {
  Future<void> _editText() async {
    final tt = _tt!;
    final range = _range;
    final text = await showDialog<String>(
      context: context,
      builder: (_) => CellTextDialog(
        boxLabel: '${columnLabel(range.c1)}${range.r1 + 1}',
        initialText: tt.cell(range.r1, range.c1).text,
        programType: tt.programType,
        year: tt.year,
        semester: tt.semester,
      ),
    );
    if (text != null && mounted) {
      final r = range.r1;
      final c = range.c1;
      _apply(_tt!.withCell(r, c, _tt!.cell(r, c).copyWith(text: text)));
    }
    _focus.requestFocus();
  }

  void _clearText() {
    _updateSelection((cell) => cell.copyWith(text: ''));
  }

  Future<void> _pickColor({required bool fill}) async {
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(fill ? 'Fill colour' : 'Text colour'),
        content: SizedBox(
          width: 320,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final color in _TimetableEditorScreenState._palette)
                InkWell(
                  onTap: () => Navigator.of(ctx).pop(color),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Color(color),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black38),
                    ),
                  ),
                ),
              ActionChip(
                label: Text(fill ? 'No fill' : 'Automatic'),
                onPressed: () => Navigator.of(ctx).pop(-1),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    _updateSelection((cell) {
      if (picked == -1) {
        return fill ? cell.copyWith(clearBg: true) : cell.copyWith(clearFg: true);
      }
      return fill ? cell.copyWith(bg: picked) : cell.copyWith(fg: picked);
    });
    _focus.requestFocus();
  }

  void _cycleSize() {
    final first = _tt!.cell(_range.r1, _range.c1).size;
    final next = (first + 1) % 3;
    _updateSelection((cell) => cell.copyWith(size: next));
  }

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
