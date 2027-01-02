part of 'timetable_editor_screen.dart';

extension _EditorCellFormat on _TimetableEditorScreenState {
  Future<void> _editText() async {
    final tt = _tt!;
    final range = _range;
    final before = tt.cell(range.r1, range.c1);
    final edit = await showDialog<CellEdit>(
      context: context,
      builder: (_) => CellTextDialog(
        boxLabel: '${columnLabel(range.c1)}${range.r1 + 1}',
        initialText: before.text,
        initialSubjectId: before.subjectId,
        initialStart: before.start,
        initialEnd: before.end,
        isTimeBox: tt.type == TimetableType.classTimetable &&
            range.c1 == 0 &&
            range.r1 > 0,
        programType: tt.programType,
        year: tt.year,
        semester: tt.semester,
      ),
    );
    if (edit != null && mounted) {
      final r = range.r1;
      final c = range.c1;
      _apply(_tt!.withCell(
        r,
        c,
        _tt!.cell(r, c).copyWith(
              text: edit.text,
              subjectId: edit.subjectId,
              start: edit.start,
              end: edit.end,
            ),
      ));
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

}
