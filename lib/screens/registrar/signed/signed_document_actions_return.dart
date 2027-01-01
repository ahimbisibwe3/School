part of 'signed_document_screen.dart';

extension _SignedDocumentActionsReturn on _SignedDocumentScreenState {
  Future<void> _return(SignedDocument d, StaffAccount? account) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Return to the Registrar'),
        content: TextField(
          controller: controller,
          maxLength: 300,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'What needs fixing?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Return'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.isEmpty || !mounted) return;
    await _run(() async {
      await _repository.returnIt(d, reason);
      await _tell(d.createdBy, NoticeKind.documentReturned, d, reason, account);
    }, 'Returned.');
  }

  Future<void> _addSigner(SignedDocument d, StaffAccount? account) async {
    final signers = <StaffAccount>[];
    try {
      signers.addAll(await StaffRepository().signers());
    } on AppFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (!mounted) return;
    final chosen = await showDialog<StaffAccount>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Who should sign as well?'),
        children: [
          if (signers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No active Principal or Deputy found.'),
            ),
          for (final s in signers)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, s),
              child: Text('${s.name}, ${s.positionLabel}'),
            ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    await _run(() async {
      await _repository.setSigner(
        d,
        signerUid: chosen.id,
        signerName: chosen.name,
      );
      await _tell(
        chosen.id,
        NoticeKind.signatureRequest,
        d,
        'Please review and sign, or return it with a reason.',
        account,
      );
    }, 'Sent to ${chosen.name}.');
  }

  Future<void> _removeSigner(SignedDocument d) =>
      _run(() => _repository.removeSigner(d), 'Signer removed.');
}
