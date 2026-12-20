// ignore_for_file: invalid_use_of_protected_member

part of 'signed_document_screen.dart';

extension _SignedDocumentActions on _SignedDocumentScreenState {
  /// Runs [work], then shows [done]; failures show their message.
  Future<void> _run(Future<void> Function() work, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await work();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true && mounted;
  }

  /// A note to one person; failing to send never undoes the change.
  Future<void> _tell(
    String toUid,
    NoticeKind kind,
    SignedDocument d,
    String body,
    StaffAccount? from,
  ) async {
    try {
      await NoticeRepository().send(
        toUid: toUid,
        kind: kind,
        title: '${d.title}: ${d.studentName}',
        body: body,
        fromName: from?.name ?? '',
        ref: (type: 'signed_document', id: d.id),
      );
    } on AppFailure {
      // The document still shows in their list.
    }
  }

  Future<void> _sign(SignedDocument d, StaffAccount? account) async {
    if (account == null) return;
    final verifies = StaffAccess.of(context).isRegistrar &&
        d.preparedBy != null &&
        d.preparedBy!.uid != account.id;
    if (!await _confirm(
      'Sign this document?',
      'Your name, initials, position and date will be printed on it'
      '${verifies ? ', with your verification mark for ${d.preparedBy!.name}\'s work' : ''}. '
      'Editing it later clears every signature.',
      'Sign',
    )) {
      return;
    }
    await _run(
      () => _repository.sign(
        d,
        name: account.name,
        position: account.positionLabel,
        verify: StaffAccess.of(context).isRegistrar,
      ),
      'Signed.',
    );
  }
}
