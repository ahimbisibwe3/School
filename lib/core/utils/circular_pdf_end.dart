part of 'result_pdf.dart';

void _circularRequirements(_ResultLayout page, CircularClass block) {
  _heading(page, '4. Student requirements');
  if (block.requirements.isEmpty) page.text('None.');
  for (final r in block.requirements) {
    page.text('${r.name}: ${r.quantity}');
  }
}

void _circularPayment(_ResultLayout page, CircularPayment pay) {
  _heading(page, '5. Mode of payment');
  if (pay.schoolPay) page.text('Pay through your School Pay code.');
  if (pay.noCash) page.text('Cash is not accepted at the Bursar\'s office.');
  if (pay.bankName.isNotEmpty || pay.accountNumber.isNotEmpty) {
    page.text('Bank: ${pay.bankName}');
    page.text('Account name: ${pay.accountName}');
    page.text('Account number: ${pay.accountNumber}');
  }
}

void _circularReporting(_ResultLayout page, CircularDates? dates) {
  _heading(page, '6. Reporting');
  if (dates == null || dates.reportingDate.isEmpty) {
    page.text('The reporting date will be announced.');
    return;
  }
  page.text(
    'Report on ${_day(dates.reportingDate)}'
    '${dates.reportingTime.isEmpty ? '' : ' before ${_clock(dates.reportingTime)}'}.',
  );
  if (dates.note.trim().isNotEmpty) page.text(dates.note.trim());
}
