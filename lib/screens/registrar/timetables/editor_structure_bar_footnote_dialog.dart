part of 'timetable_editor_screen.dart';

extension _EditorStructureBarFootnoteDialog on _TimetableEditorScreenState {
  /// Add a footnote, or (with [index]) edit or remove one.
  Future<void> _footnoteDialog({int? index}) async {
    final tt = _tt!;
    final at = index;
    final editing = at != null;
    final controller =
        TextEditingController(text: at != null ? tt.footnotes[at] : '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(editing ? 'Edit footnote' : 'Add footnote'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          if (editing)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('\u0000remove'),
              child: const Text('Remove'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    final notes = [...tt.footnotes];
    if (result == '\u0000remove') {
      if (at != null) notes.removeAt(at);
    } else {
      final text = result.trim();
      if (text.isEmpty) {
        if (at != null) notes.removeAt(at);
      } else if (at != null) {
        notes[at] = text;
      } else {
        notes.add(text);
      }
    }
    _apply(tt.copyWith(footnotes: notes));
    _focus.requestFocus();
  }
}
