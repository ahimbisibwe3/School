import 'dart:typed_data';
import '../../data/models/carried_balance.dart';
import '../../data/models/circular.dart';
import '../../data/models/circular_class.dart';
import '../../data/models/circular_dates.dart';
import '../../data/models/circular_issue.dart';
import 'result_pdf.dart';

/// The circular exactly as it was given to a student (the frozen copy), as a
/// PDF. Not for an uploaded file, which already is a file.
Uint8List circularIssuePdf(
  CircularIssue issue,
  String studentName, {
  Uint8List? logo,
}) {
  final snap = issue.snapshot;
  if (snap == null) throw StateError('This circular is an uploaded file.');
  Map<String, dynamic>? map(Object? v) =>
      v == null ? null : Map<String, dynamic>.from(v as Map);
  final block = CircularClass.fromMap(map(snap['class'])!);
  final dates = map(snap['dates']);
  final balance = map(snap['balance']);
  return circularPdf(
    Circular.fromMap(issue.semester, {...snap, 'status': 'published'}),
    [block],
    dates: {if (dates != null) block.classKey: CircularDates.fromMap(dates)},
    logo: logo,
    studentName: studentName,
    paymentNumber: issue.paymentNumber,
    balance: balance == null ? null : CarriedBalance.fromMap(balance),
  );
}
