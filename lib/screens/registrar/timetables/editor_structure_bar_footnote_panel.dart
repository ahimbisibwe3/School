part of 'timetable_editor_screen.dart';

extension _EditorStructureBarFootnotePanel on _TimetableEditorScreenState {
  /// The footnotes in a sheet; tap one to edit or remove it.
  Future<void> _footnotesSheet(Timetable tt) async {
    final full = tt.footnotes.length >= Timetable.maxFootnotes;
    final action = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Footnotes',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: TextButton.icon(
                  onPressed: () => Navigator.of(ctx).pop(-1),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add footnote'),
                ),
              ),
              if (tt.footnotes.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: Text(
                    'None yet. Students and staff see footnotes under the table.',
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (var i = 0; i < tt.footnotes.length; i++)
                        ListTile(
                          dense: true,
                          leading: Text('${i + 1}.'),
                          title: Text(tt.footnotes[i]),
                          trailing: const Icon(Icons.edit_outlined, size: 18),
                          onTap: () => Navigator.of(ctx).pop(i),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    if (action == -1) {
      if (full) {
        _snack('A timetable can have up to ${Timetable.maxFootnotes} footnotes.');
      } else {
        await _footnoteDialog();
      }
    } else {
      await _footnoteDialog(index: action);
    }
  }
}
