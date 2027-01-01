part of 'signed_document_screen.dart';

extension _SignedDocumentButtons on _SignedDocumentScreenState {
  Widget _actions(
    SignedDocument d,
    ResultDocument document,
    StaffAccount? account,
  ) {
    final access = StaffAccess.of(context);
    final me = _me ?? '';
    final open = !d.isReleased;
    final canEdit = access.isRegistrarDuty && !d.isReleased;
    final canSignAsRegistrar = access.isRegistrar &&
        open &&
        !d.signedBy(me) &&
        (d.status == SignedDocumentStatus.draft ||
            d.status == SignedDocumentStatus.awaitingSignature);
    final canSignAsSigner = access.isPrincipalLevel &&
        d.signerUid == me &&
        d.status == SignedDocumentStatus.awaitingSignature &&
        !d.signedBy(me);
    final signerSigned = d.signerUid != null && d.signedBy(d.signerUid!);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (canSignAsRegistrar || canSignAsSigner)
          FilledButton.icon(
            onPressed: _busy ? null : () => _sign(d, account),
            icon: const Icon(Icons.draw),
            label: const Text('Sign'),
          ),
        if (canSignAsSigner)
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _return(d, account),
            icon: const Icon(Icons.undo),
            label: const Text('Return with a reason'),
          ),
        if (canEdit)
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _edit(d),
            icon: const AppIcon(AppIcons.pencil),
            label: const Text('Edit'),
          ),
        if (access.isRegistrar && open)
          ..._registrarButtons(d, account, me, signerSigned),
        if (d.isReleased && (access.isRegistrar || access.isPrincipalLevel))
          FilledButton.icon(
            onPressed: _busy ? null : () => _savePdf(d, document),
            icon: const AppIcon(AppIcons.pageFacingUp),
            label: const Text('Save PDF'),
          ),
      ],
    );
  }

  List<Widget> _registrarButtons(
    SignedDocument d,
    StaffAccount? account,
    String me,
    bool signerSigned,
  ) {
    return [
      if (!signerSigned)
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _addSigner(d, account),
          icon: const AppIcon(AppIcons.personAdd),
          label: Text(d.signerUid == null
              ? 'Add signer'
              : 'Change signer'),
        ),
      if (d.signerUid != null && !signerSigned)
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _removeSigner(d),
          icon: const Icon(Icons.person_remove),
          label: const Text('Remove signer'),
        ),
      if (d.isFullySigned(me) &&
          d.status != SignedDocumentStatus.returned)
        FilledButton.icon(
          onPressed: _busy ? null : () => _release(d),
          icon: const Icon(Icons.send),
          label: const Text('Release'),
        ),
      TextButton.icon(
        onPressed: _busy ? null : () => _delete(d),
        icon: const Icon(Icons.delete_outline),
        label: const Text('Delete'),
      ),
    ];
  }
}
