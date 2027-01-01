part of 'timetable_editor_screen.dart';

extension _EditorScaffold on _TimetableEditorScreenState {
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
