// ignore_for_file: invalid_use_of_protected_member

part of 'timetable_editor_screen.dart';

/// Always-visible controls under the grid: add or delete rows and columns,
/// and the footnotes.
extension _EditorStructureBar on _TimetableEditorScreenState {
  Widget _barButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
    );
  }

  Widget _barMenu({
    required IconData icon,
    required String label,
    required List<(String, VoidCallback)> items,
  }) {
    return PopupMenuButton<int>(
      tooltip: label,
      onSelected: (i) => items[i].$2(),
      itemBuilder: (_) => [
        for (var i = 0; i < items.length; i++)
          PopupMenuItem<int>(value: i, child: Text(items[i].$1)),
      ],
      child: IgnorePointer(
        child: _barButton(icon: icon, label: label, onPressed: () {}),
      ),
    );
  }

  Widget _structureBar(Timetable tt) {
    final range = _range;
    final rowsWord = range.rowCount > 1 ? 'rows' : 'row';
    final colsWord = range.colCount > 1 ? 'columns' : 'column';
    return Material(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _barMenu(
                  icon: Icons.add,
                  label: 'Add row',
                  items: [
                    ('Above the selection', () => _insertRow(below: false)),
                    ('Below the selection', () => _insertRow(below: true)),
                  ],
                ),
                _barButton(
                  icon: Icons.delete_outline,
                  label: 'Delete $rowsWord',
                  onPressed: _deleteRows,
                ),
                _barMenu(
                  icon: Icons.add,
                  label: 'Add column',
                  items: [
                    ('Left of the selection', () => _insertCol(right: false)),
                    ('Right of the selection', () => _insertCol(right: true)),
                  ],
                ),
                _barButton(
                  icon: Icons.delete_outline,
                  label: 'Delete $colsWord',
                  onPressed: _deleteCols,
                ),
              ],
            ),
            const SizedBox(height: 8),
            _footnotePanel(tt),
          ],
        ),
      ),
    );
  }
}
