part of 'timetable_editor_screen.dart';

extension _EditorScaffoldMore on _TimetableEditorScreenState {
  AppBar _editorAppBar(Timetable tt) {
    return AppBar(
      title: Row(
        children: [
          Flexible(
            child: Text(tt.title, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 8),
          Chip(
            label: Text(tt.isPublished ? 'Published' : 'Draft'),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.undo),
          tooltip: 'Undo (Ctrl+Z)',
          onPressed: _undo.isEmpty ? null : _undoAction,
        ),
        IconButton(
          icon: const Icon(Icons.redo),
          tooltip: 'Redo (Ctrl+Y)',
          onPressed: _redo.isEmpty ? null : _redoAction,
        ),
        _saving
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : IconButton(
                icon: Icon(_dirty ? Icons.save : Icons.save_outlined),
                tooltip: 'Save (Ctrl+S)',
                onPressed: _dirty ? _save : null,
              ),
        _editorMenu(tt),
      ],
    );
  }
}
