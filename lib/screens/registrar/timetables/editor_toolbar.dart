// ignore_for_file: invalid_use_of_protected_member

part of 'timetable_editor_screen.dart';

extension _EditorToolbar on _TimetableEditorScreenState {
  Widget _tool(
    IconData icon,
    String tooltip,
    VoidCallback? onPressed, {
    bool active = false,
  }) {
    return IconButton(
      icon: Icon(icon),
      tooltip: tooltip,
      onPressed: onPressed,
      color: active ? AppColors.primary : null,
      style: active
          ? IconButton.styleFrom(
              backgroundColor: AppColors.primary.withAlpha(30),
            )
          : null,
    );
  }

  Widget _divider() => const SizedBox(
        height: 28,
        child: VerticalDivider(width: 12),
      );

  Widget _toolbar(Timetable tt) {
    final first = tt.cell(_range.r1, _range.c1);
    return Material(
      elevation: 1,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            _tool(Icons.edit, 'Edit text', _editText),
            _tool(Icons.format_color_fill, 'Fill colour',
                () => _pickColor(fill: true)),
            _tool(Icons.format_color_text, 'Text colour',
                () => _pickColor(fill: false)),
            _tool(Icons.format_bold, 'Bold (Ctrl+B)', () {
              final on = !_allBold;
              _updateSelection((c) => c.copyWith(bold: on));
            }, active: _allBold),
            _tool(Icons.format_italic, 'Italic (Ctrl+I)', () {
              final on = !_allItalic;
              _updateSelection((c) => c.copyWith(italic: on));
            }, active: _allItalic),
            _tool(Icons.format_size, 'Text size', _cycleSize),
            _tool(Icons.text_fields, 'Font', _pickFont),
            _tool(Icons.format_align_left, 'Align left',
                () => _updateSelection((c) => c.copyWith(align: 0)),
                active: first.align == 0),
            _tool(Icons.format_align_center, 'Align centre',
                () => _updateSelection((c) => c.copyWith(align: 1)),
                active: first.align == 1),
            _tool(Icons.format_align_right, 'Align right',
                () => _updateSelection((c) => c.copyWith(align: 2)),
                active: first.align == 2),
            _tool(Icons.format_clear, 'Clear formatting',
                () => _updateSelection((c) => TimetableCell(
                    text: c.text,
                    subjectId: c.subjectId,
                    start: c.start,
                    end: c.end,
                  ))),
            _divider(),
            _tool(Icons.unfold_less, 'Narrower column', () => _resizeCols(-20)),
            _tool(Icons.unfold_more, 'Wider column', () => _resizeCols(20)),
            _divider(),
            _tool(Icons.zoom_out, 'Zoom out', _zoom.zoomOut),
            ValueListenableBuilder<double>(
              valueListenable: _zoom,
              builder: (_, __, ___) => TextButton(
                onPressed: _zoom.reset,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(48, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                child: Text(_zoom.label, style: const TextStyle(fontSize: 12)),
              ),
            ),
            _tool(Icons.zoom_in, 'Zoom in', _zoom.zoomIn),
            _divider(),
            _tool(Icons.select_all, 'Select a range: tap here, then the far corner',
                () => setState(() => _rangeMode = !_rangeMode),
                active: _rangeMode),
          ],
        ),
      ),
    );
  }
}
