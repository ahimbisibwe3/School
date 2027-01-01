part of 'fee_export.dart';

/// Starts with a BOM so Excel reads UTF-8.
Uint8List feesCsv(List<StudentFee> fees) {
  // Text a spreadsheet would run as a formula gets a leading apostrophe.
  String text(String value) {
    final safe = RegExp(r'^[=+\-@\t\r]').hasMatch(value) ? "'$value" : value;
    return '"${safe.replaceAll('"', '""')}"';
  }

  final lines = [
    'Name,Payment code,Admission number,Programme,Year,Semester,Tuition,Brought forward,Paid,Balance,Status',
    for (final f in fees)
      [
        text(f.name),
        text(f.paymentNumber),
        text(f.admissionNumber),
        text(_programme(f)),
        f.year,
        f.semester,
        f.tuition,
        f.broughtForward,
        f.paid,
        f.balance,
        text(f.status.label),
      ].join(','),
  ];
  return Uint8List.fromList(utf8.encode('﻿${lines.join('\r\n')}\r\n'));
}
