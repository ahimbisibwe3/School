part of 'application_status_screen.dart';

extension _ApplicationStatusScreenStateApplicationPdf on _ApplicationStatusScreenState {
  Uint8List? _applicationPdf(ApplicationState state, {Uint8List? photo}) {
    final c = state.copy;
    if (c == null) return null;
    return buildAdmissionPdf(
      title: 'Application for admission',
      photo: photo,
      rows: applicationPdfRows(
        reference: _reference.text.trim().toUpperCase(),
        intake: state.intake,
        programmes: state.programmes,
        fullName: c.text('fullName'),
        gender: c.text('gender'),
        dateOfBirth: c.text('dateOfBirth'),
        phone: c.text('phone'),
        email: c.text('email'),
        sponsorName: c.text('sponsorName'),
        sponsorPhone: c.text('sponsorPhone'),
        previousSchool: c.text('previousSchool'),
        indexNumber: c.text('indexNumber'),
        grades: c.grades,
        documents: c.documents,
        method: c.text('method'),
        transactionId: c.text('transactionId'),
        note: state.receipt == null
            ? notAReceipt
            : 'The application fee has been confirmed. See your receipt.',
      ),
    );
  }

  /// The copy with the applicant's own photo; without it if it cannot be
  /// fetched, so a weak connection never blocks the download.
  Future<Uint8List?> _pdfWithPhoto(ApplicationState state) async {
    Uint8List? photo;
    try {
      photo = await _api.myPhoto(_reference.text.trim(), _phone.text.trim());
    } on AppFailure {
      photo = null;
    }
    return _applicationPdf(state, photo: photo);
  }

  List<Widget> _copyButtons(ApplicationState state) {
    if (state.copy == null) return const [];
    final name = 'Application ${_reference.text.trim().toUpperCase()}.pdf';
    return [
      OutlinedButton.icon(
        onPressed: () async {
          final pdf = await _pdfWithPhoto(state);
          if (pdf != null && mounted) await saveToPhone(context, name, pdf);
        },
        icon: const Icon(Icons.download),
        label: const Text('Download application (PDF)'),
      ),
      OutlinedButton.icon(
        onPressed: () async {
          final pdf = await _pdfWithPhoto(state);
          if (pdf != null && mounted) await openToPrint(context, name, pdf);
        },
        icon: const AppIcon(AppIcons.print),
        label: const Text('Open to print'),
      ),
    ];
  }
}
