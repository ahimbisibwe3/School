part of 'timetable_editor_screen.dart';

extension _EditorScaffold on _TimetableEditorScreenState {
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

  Widget _editorMenu(Timetable tt) {
    return PopupMenuButton<String>(
      onSelected: (value) {
        switch (value) {
          case 'details':
            _editDetails();
          case 'structure':
            _structureDialog();
          case 'footnotes':
            _editFootnotes();
          case 'publish':
            _togglePublish();
          case 'delete':
            _delete();
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: 'details',
          child: Text('Title, type and audience'),
        ),
        const PopupMenuItem(
          value: 'structure',
          child: Text('Insert or delete rows and columns'),
        ),
        const PopupMenuItem(
          value: 'footnotes',
          child: Text('Edit all footnotes as text'),
        ),
        PopupMenuItem(
          value: 'publish',
          child: Text(tt.isPublished ? 'Unpublish' : 'Publish'),
        ),
        if (StaffAccess.of(context).isRegistrar)
          const PopupMenuItem(
            value: 'delete',
            child: Text('Delete'),
          ),
      ],
    );
  }

  Widget _editorBody(Timetable tt, CellRange range, String status) {
    return Column(
      children: [
        _toolbar(tt),
        Expanded(
          child: ZoomableTimetableGrid(
            controller: _zoom,
            timetable: tt,
            editable: true,
            selection: range,
            onCellTap: _onCellTap,
            onCellDoubleTap: _onCellDoubleTap,
            onRowHeaderTap: _selectRow,
            onColHeaderTap: _selectCol,
            onRowHeaderMenu: (r, at) => _headerMenu(row: true, at: at),
            onColHeaderMenu: (c, at) => _headerMenu(row: false, at: at),
          ),
        ),
        _structureBar(tt),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          color: AppColors.primary.withAlpha(25),
          child: Text(
            status,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
