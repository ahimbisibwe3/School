// ignore_for_file: invalid_use_of_protected_member

part of 'timetable_editor_screen.dart';

/// One slim line under the grid: the footnotes. Rows and columns are changed
/// from the row numbers and column letters, as in a spreadsheet.
extension _EditorStructureBar on _TimetableEditorScreenState {
  Widget _structureBar(Timetable tt) {
    final count = tt.footnotes.length;
    final full = count >= Timetable.maxFootnotes;
    return Material(
      elevation: 2,
      child: InkWell(
        onTap: () => _footnotesSheet(tt),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                const Icon(Icons.notes, size: 18),
                const SizedBox(width: 8),
                Text(
                  count == 0 ? 'Footnotes' : 'Footnotes ($count)',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: 'Add footnote',
                  onPressed: full
                      ? () => _snack(
                          'A timetable can have up to ${Timetable.maxFootnotes} footnotes.')
                      : () => _footnoteDialog(),
                ),
                const Icon(Icons.expand_less),
                const SizedBox(width: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
