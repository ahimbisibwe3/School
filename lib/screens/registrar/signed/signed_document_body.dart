part of 'signed_document_screen.dart';

extension _SignedDocumentBody on _SignedDocumentScreenState {
  Widget _buildBody(SignedDocument d) {
    final access = StaffAccess.of(context);
    final me = _me ?? '';
    final account = context.read<AuthProvider>().staffAccount;
    final document = ResultDocumentJson.fromJsonText(d.content);
    final style = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ..._summary(d, style),
        const SizedBox(height: 8),
        ..._signatureList(d, style),
        const SizedBox(height: 12),
        _actions(d, document, account),
        if (!d.isReleased && access.isRegistrar && !d.isFullySigned(me))
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'It can be released once you and any chosen signer have signed.',
            ),
          ),
        if (!d.isReleased && access.isRegistrarDuty && !access.isRegistrar)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Only the Registrar signs and releases it. Editing it clears '
              'every signature.',
            ),
          ),
        const Divider(height: 32),
        ..._documentPreview(document, style),
      ],
    );
  }
}
