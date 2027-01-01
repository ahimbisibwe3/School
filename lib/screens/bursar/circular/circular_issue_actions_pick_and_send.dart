// ignore_for_file: invalid_use_of_protected_member
part of 'circular_issue_screen.dart';

extension _CircularIssueActionsPickAndSend on _CircularIssueScreenState {
  /// Picks a picture or file and sends it. A new name each time, because the
  /// bucket never overwrites a file.
  Future<CircularIssue?> _pickAndSend(
    StudentFee fee,
    CircularClass block,
  ) async {
    final picked = await FilePicker.platform.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: IssuedFile.extensions,
    );
    final file = picked?.files.single;
    if (file == null || file.bytes == null || !mounted) return null;
    final dot = file.name.lastIndexOf('.');
    final ext = dot < 0 ? '' : file.name.substring(dot + 1).toLowerCase();
    final base = (dot < 0 ? file.name : file.name.substring(0, dot)).replaceAll(
      RegExp(r'[^A-Za-z0-9 _-]'),
      '_',
    );
    final name = '${base}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    setState(() => _busy = true);
    try {
      final sent = await _files.upload(
        widget.semester,
        fee.paymentNumber,
        name,
        file.bytes!,
        IssuedFile.contentTypes[ext] ?? 'application/octet-stream',
      );
      return CircularIssue.uploaded(
        widget.semester,
        fee.paymentNumber,
        block.classKey,
        sent,
      );
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
