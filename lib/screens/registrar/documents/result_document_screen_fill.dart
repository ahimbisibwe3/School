// ignore_for_file: invalid_use_of_protected_member
part of 'result_document_screen.dart';

extension _ResultDocumentScreenStateFill on _ResultDocumentScreenState {
  void _fill() {
    _document = ResultDocument.build(
      student: widget.student!,
      template: _template!,
      coursework: _coursework,
      uhpab: _uhpab,
      issued: DateFormat('d MMMM yyyy').format(DateTime.now()),
      only: _only,
      school: _school,
      history: _history,
    );
    _edited = false;
    _version++;
  }

  Future<void> _choose((int, int)? only) async {
    if (!await _confirmDiscard() || !mounted) {
      // Puts the picker back on the document that is still shown.
      if (mounted) setState(() => _version++);
      return;
    }
    setState(() {
      _only = only;
      _fill();
    });
  }

  Future<void> _savePdf() async {
    final existing = widget.existing;
    final kind = existing != null
        ? existing.kind
        : _only == null
            ? 'transcript'
            : 'results_Y${_only!.$1}S${_only!.$2}';
    final number = existing?.admissionNumber ?? widget.student!.admissionNumber;
    final logo = await rootBundle.load('assets/images/school_logo.jpg');
    final photo = await StudentBioRepository()
        .officialPhoto(AdmissionNumber.bioKey(number));
    if (!mounted) return;
    await saveToPhone(
      context,
      '${kind}_${AdmissionNumber.bioKey(number)}.pdf',
      resultPdf(
        _document!,
        logo: logo.buffer.asUint8List(logo.offsetInBytes, logo.lengthInBytes),
        photo: photo,
      ),
    );
  }
}
