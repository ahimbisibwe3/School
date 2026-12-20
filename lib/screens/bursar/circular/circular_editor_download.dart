// ignore_for_file: invalid_use_of_protected_member
part of 'circular_editor_screen.dart';

extension _CircularEditorDownload on _CircularEditorScreenState {
  /// The circular as a PDF: the chosen classes, one per page, with the
  /// Registrar's reporting dates as they stand now.
  Future<void> _download(Circular c, List<CircularClass> blocks) async {
    setState(() => _busy = true);
    try {
      final logo = await rootBundle.load('assets/images/school_logo.jpg');
      final dates = await _repository.watchDates(widget.semester).first;
      if (!mounted) return;
      final one = blocks.length == 1 ? '_${blocks.first.classKey}' : '';
      await saveToPhone(
        context,
        'circular_${widget.semester}$one.pdf',
        circularPdf(
          c,
          blocks,
          dates: dates,
          logo: logo.buffer.asUint8List(logo.offsetInBytes, logo.lengthInBytes),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not make the PDF.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
