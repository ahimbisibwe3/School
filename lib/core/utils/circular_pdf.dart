part of 'result_pdf.dart';

/// The semester circular as A4 pages, one class after another, each starting
/// on a new page. [dates] are the Registrar's reporting dates by class key.
/// With [studentName] and [balance] the first part shows that student's own
/// balance from before; without them that part is left out.
Uint8List circularPdf(
  Circular circular,
  List<CircularClass> blocks, {
  Map<String, CircularDates> dates = const {},
  Uint8List? logo,
  String? studentName,
  String? paymentNumber,
  CarriedBalance? balance,
  List<(String, String)> bio = const [],

  /// Parts taken out of this student's circular (see `StudentDraft.sections`).
  Set<String> removed = const {},
  String schoolName = 'configsch',
}) {
  final size = logo == null ? null : jpegSize(logo);
  final page = _ResultLayout(545);
  for (var i = 0; i < blocks.length; i++) {
    if (i > 0) page.newPage();
    _circularHeading(page, circular, schoolName, size);
    page.sectionNo = studentName != null ? 0 : null;
    if (studentName != null) {
      _circularStudent(
        page,
        studentName,
        paymentNumber,
        removed.contains('before') ? null : balance,
        bio: bio,
      );
    }
    if (!removed.contains('fees')) _circularFees(page, blocks[i]);
    if (!removed.contains('plan')) _circularPlan(page, blocks[i]);
    if (!removed.contains('requirements')) {
      _circularRequirements(page, blocks[i]);
    }
    if (!removed.contains('payment')) _circularPayment(page, circular.payment);
    if (!removed.contains('reporting')) {
      _circularReporting(page, dates[blocks[i].classKey]);
    }
    if (circular.closing.trim().isNotEmpty) {
      page.y -= 6;
      page.text(circular.closing);
    }
  }
  final pages = page.pages;
  for (var i = 0; i < pages.length; i++) {
    pages[i].writeln(
      'BT /F1 8 Tf 500 30 Td (Page ${i + 1} of ${pages.length}) Tj ET',
    );
  }
  return _assemble(
    [for (final p in pages) p.toString()],
    {if (size != null) 'Logo': (logo!, size)},
  );
}
