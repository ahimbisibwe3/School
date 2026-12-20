part of 'result_pdf.dart';

/// A4 result slip or transcript, multi-page; [logo] is a colour JPEG. With
/// [signatures] (a document kept for signing) the page shows only the people
/// who signed, in place of the two signature lines to sign by hand; [marks]
/// are printed under them (prepared by, verified by).
Uint8List resultPdf(
  ResultDocument document, {
  Uint8List? logo,
  Uint8List? photo,
  List<PrintedSignature>? signatures,
  List<String> marks = const [],
}) {
  final size = logo == null ? null : jpegSize(logo);
  final photoSize = photo == null ? null : jpegSize(photo);
  // Where heading text must stop, left of the photo.
  final right = photoSize == null ? 545 : 545 - _photoSide - 10;
  final page = _ResultLayout(right);
  _drawHeading(page, document, size, photoSize);
  _drawSections(page, document);
  _drawSigning(page, document, signatures, marks);

  final pages = page.pages;
  for (var i = 0; i < pages.length; i++) {
    const y = 30;
    pages[i].writeln('BT /F1 8 Tf 500 $y Td '
        '(Page ${i + 1} of ${pages.length}) Tj ET');
  }
  return _assemble(
    [for (final page in pages) page.toString()],
    {
      if (size != null) 'Logo': (logo!, size),
      if (photoSize != null) 'Photo': (photo!, photoSize),
    },
  );
}
