part of 'fee_export.dart';

/// A one-page A4 clearance slip to print and stamp. With [signerName] (the
/// Bursar's own name from their account) it carries the signature: name,
/// position and date. Without, it keeps blank lines to sign by hand.
Uint8List clearancePdf(
  StudentFee fee,
  DateTime issued, {
  String? signerName,
  String signerPosition = 'Bursar',
}) {
  final content = StringBuffer();
  var y = 780;
  void line(String value, {int size = 12, bool bold = false, int gap = 22}) {
    // Long values continue on the next line.
    var rest = value;
    do {
      var cut = rest.length;
      if (cut > 60) {
        final space = rest.lastIndexOf(' ', 60);
        cut = space > 0 ? space : 60;
      }
      content.writeln('BT /${bold ? 'F2' : 'F1'} $size Tf 60 $y Td '
          '(${_pdfText(rest.substring(0, cut))}) Tj ET');
      rest = rest.substring(cut).trimLeft();
      y -= gap;
    } while (rest.isNotEmpty);
  }

  line('configsch', size: 18, bold: true, gap: 30);
  line('Tuition Clearance Slip', size: 14, bold: true, gap: 40);
  line('Name: ${fee.name}');
  line('Admission number: ${fee.admissionNumber.isEmpty ? 'Not yet given' : fee.admissionNumber}');
  line('Payment code: ${fee.paymentNumber}');
  // The built-in PDF font has no long dash.
  line('Programme: ${_programme(fee).replaceAll('–', '-')}');
  line('Year ${fee.year}, Semester ${fee.semester}', gap: 34);
  line('Tuition: ${formatUgx(fee.tuition)}');
  if (fee.broughtForward > 0) {
    line('Brought forward: ${formatUgx(fee.broughtForward)}');
  }
  line('Paid: ${formatUgx(fee.paid)}');
  if (fee.balance < 0) line('Credit: ${formatUgx(-fee.balance)}');
  y -= 12;
  line('Status: CLEARED', bold: true);
  line('Date issued: ${DateFormat('d MMM yyyy').format(issued)}', gap: 60);
  final signer = signerName?.trim() ?? '';
  if (signer.isEmpty) {
    line('Bursar: ______________________________', gap: 40);
    line('Signature: ___________________________', gap: 60);
  } else {
    line('Signed by: $signer', gap: 22);
    line('Position: $signerPosition', gap: 22);
    line('Date signed: ${DateFormat('d MMM yyyy').format(issued)}', gap: 60);
  }
  line('Valid only with the Bursar\'s signature and the school stamp.', size: 10);

  const font = '<< /Type /Font /Subtype /Type1 /Encoding /WinAnsiEncoding '
      '/BaseFont /Helvetica';
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>',
    '$font >>',
    '$font-Bold >>',
    '<< /Length ${content.length} >>\nstream\n${content}endstream',
  ];
  // Every character is one byte, so string lengths are byte offsets.
  final pdf = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(pdf.length);
    pdf.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xref = pdf.length;
  pdf.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    pdf.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  pdf.write('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
      'startxref\n$xref\n%%EOF\n');
  return latin1.encode(pdf.toString());
}
