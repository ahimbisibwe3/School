part of 'signed_documents_screen.dart';

/// Result slips and transcripts kept for signing. The Registrar sees them all;
/// the Principal and Deputy see what waits for them, and what was released.
class SignedDocumentsScreen extends StatelessWidget {
  const SignedDocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final access = StaffAccess.of(context);
    final repository = SignedDocumentRepository();
    final drawer = appDrawer(context, current: 'signed-documents');
    if (access.isRegistrarDuty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Signed documents')),
        drawer: drawer,
        body: _DocumentList(
          stream: repository.watchAll(),
          empty: 'Nothing kept for signing yet. Open a student, prepare a '
              'slip or transcript and tap Keep for signing.',
        ),
      );
    }
    // Principal and Deputy.
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Signed documents'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Waiting for me'), Tab(text: 'Released')],
          ),
        ),
        drawer: drawer,
        body: TabBarView(
          children: [
            _DocumentList(
              stream: repository.watchForSigner(),
              keep: (d) => d.status == SignedDocumentStatus.awaitingSignature,
              empty: 'Nothing is waiting for your signature.',
            ),
            _DocumentList(
              stream: repository.watchReleased(),
              empty: 'No released documents yet.',
            ),
          ],
        ),
      ),
    );
  }
}
