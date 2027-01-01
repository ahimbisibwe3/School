// ignore_for_file: invalid_use_of_protected_member
part of 'release_report_screen.dart';

extension _ReportFiguresLines on _ReleaseReportScreenState {
  void _removeLine(int i) => setState(() => _lines.removeAt(i).dispose());

  void _removeComment(int i) =>
      setState(() => _comments.removeAt(i).dispose());

  /// The Add button: a record, a value or a comment.
  Future<void> _addMenu() async {
    final pick = await showModalBottomSheet<int>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.format_list_numbered),
              title: const Text('Add a record'),
              subtitle: const Text('A name with a number'),
              onTap: () => Navigator.pop(sheet, 0),
            ),
            ListTile(
              leading: const Icon(Icons.short_text),
              title: const Text('Add a value'),
              subtitle: const Text('A name with a text'),
              onTap: () => Navigator.pop(sheet, 1),
            ),
            ListTile(
              leading: const Icon(Icons.comment_outlined),
              title: const Text('Add a comment'),
              subtitle: const Text('A comment to the Directors'),
              onTap: () => Navigator.pop(sheet, 2),
            ),
          ],
        ),
      ),
    );
    if (pick == null || !mounted) return;
    switch (pick) {
      case 0:
        _addRecord();
      case 1:
        _addValue();
      default:
        _addComment();
    }
  }

  Widget _lineRow(int i) {
    final line = _lines[i];
    return Row(
      key: ObjectKey(line),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: line.name,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: line.isText ? 'Value name' : 'Record',
              counterText: '',
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: line.isText ? 140 : 96,
          child: TextField(
            controller: line.value,
            maxLength: line.isText ? 120 : null,
            keyboardType:
                line.isText ? TextInputType.text : TextInputType.number,
            decoration: InputDecoration(
              labelText: line.isText ? 'Value' : 'Number',
              counterText: '',
            ),
          ),
        ),
        IconButton(
          tooltip: line.isText ? 'Remove this value' : 'Remove this record',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _removeLine(i),
        ),
      ],
    );
  }
}
