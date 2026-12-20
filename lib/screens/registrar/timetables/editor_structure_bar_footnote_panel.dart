part of 'timetable_editor_screen.dart';

extension _EditorStructureBarFootnotePanel on _TimetableEditorScreenState {
  Widget _footnotePanel(Timetable tt) {
    final full = tt.footnotes.length >= Timetable.maxFootnotes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Text('Footnotes',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const Spacer(),
            TextButton.icon(
              onPressed: full
                  ? () => _snack(
                      'A timetable can have up to ${Timetable.maxFootnotes} footnotes.')
                  : () => _footnoteDialog(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add footnote'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        if (tt.footnotes.isEmpty)
          const Text('None yet. Students and staff see footnotes under the table.',
              style: TextStyle(fontSize: 12))
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 96),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < tt.footnotes.length; i++)
                    InkWell(
                      onTap: () => _footnoteDialog(index: i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${i + 1}.  ',
                                style: const TextStyle(fontSize: 12)),
                            Expanded(
                              child: Text(tt.footnotes[i],
                                  style: const TextStyle(fontSize: 12)),
                            ),
                            const Icon(Icons.edit_outlined, size: 14),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
