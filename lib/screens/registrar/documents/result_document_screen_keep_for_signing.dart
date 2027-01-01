// ignore_for_file: invalid_use_of_protected_member
part of 'result_document_screen.dart';

extension _ResultDocumentScreenStateKeepForSigning on _ResultDocumentScreenState {
  /// Keeps the document for signing (or saves the edit of a kept one), which
  /// clears every signature on it.
  Future<void> _keepForSigning() async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final document = _document!;
    final existing = widget.existing;
    final repository = SignedDocumentRepository();
    final account = context.read<AuthProvider>().staffAccount;
    if (account == null) return;
    setState(() => _busy = true);
    try {
      if (existing != null) {
        await repository.edit(
          existing,
          title: document.title,
          content: document.toJsonText(),
          editorName: account.name,
          editorPosition: account.positionLabel,
        );
        _edited = false;
        if (mounted) router.pop();
      } else {
        final student = widget.student!;
        final id = await repository.create(
          kind: _only == null ? 'transcript' : 'result_slip',
          admissionNumber: student.admissionNumber,
          studentName: student.name,
          title: document.title,
          content: document.toJsonText(),
          createdByName: account.name,
          createdByPosition: account.positionLabel,
        );
        _edited = false;
        if (mounted) router.pushReplacement(AppRoutes.signedDocument, extra: id);
      }
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveTemplate() async {
    final messenger = ScaffoldMessenger.of(context);
    final document = _document!;
    final values = {
      ...document.wording,
      // Comes from the school's codes each time.
      'accreditation': '',
      _only == null ? 'transcriptTitle' : 'slipTitle': document.title,
    };
    setState(() => _busy = true);
    try {
      await _templates.save(values);
      _template = DocumentTemplate.fromMap(values);
      messenger.showSnackBar(
        const SnackBar(content: Text('Saved as the school template.')),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// A change to the document's text.
  void _change(VoidCallback apply) {
    apply();
    if (!_edited) setState(() => _edited = true);
  }
}
