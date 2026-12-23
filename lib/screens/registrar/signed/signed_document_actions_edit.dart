part of 'signed_document_screen.dart';

extension _SignedDocumentActionsEdit on _SignedDocumentScreenState {
  Future<void> _edit(SignedDocument d) async {
    if (d.signatures.isNotEmpty &&
        !await _confirm(
          'Edit this document?',
          'Editing clears every signature on it. It goes back to the signer '
              'if one is chosen.',
          'Edit',
        )) {
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ResultDocumentScreen(existing: d)),
    );
  }

  Future<void> _release(SignedDocument d) async {
    if (!await _confirm(
      'Release this document?',
      'A released document never changes. A correction becomes a new '
      'document.',
      'Release',
    )) {
      return;
    }
    await _run(() => _repository.release(d), 'Released.');
  }

  Future<void> _delete(SignedDocument d) async {
    if (!await _confirm(
      'Delete this document?',
      'It is removed for good. Results are not affected.',
      'Delete',
    )) {
      return;
    }
    await _run(() async {
      await _repository.delete(d);
      if (mounted) Navigator.of(context).pop();
    }, 'Deleted.');
  }

  Future<void> _savePdf(SignedDocument d, ResultDocument document) async {
    final logo = await rootBundle.load('assets/images/school_logo.jpg');
    if (!mounted) return;
    final photo = await StudentBioRepository()
        .officialPhoto(AdmissionNumber.bioKey(d.admissionNumber));
    if (!mounted) return;
    await saveToPhone(
      context,
      '${d.kind}_signed_${AdmissionNumber.bioKey(d.admissionNumber)}.pdf',
      resultPdf(
        document,
        logo: logo.buffer.asUint8List(logo.offsetInBytes, logo.lengthInBytes),
        photo: photo,
        signatures: [
          for (final s in d.signatures)
            (name: s.printedName, position: s.position, date: s.signedAt),
        ],
        marks: [
          if (d.preparedBy != null) 'Prepared by: ${d.preparedBy!.line()}',
          if (d.verifiedBy != null) 'Verified by: ${d.verifiedBy!.line()}',
        ],
      ),
    );
  }
}
