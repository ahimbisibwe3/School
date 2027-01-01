import 'dart:typed_data';
import '../../data/models/carried_balance.dart';
import '../../data/models/circular.dart';
import '../../data/models/circular_class.dart';
import '../../data/models/circular_dates.dart';
import '../../data/models/circular_issue.dart';
import '../../data/models/school_bio.dart';
import 'result_pdf.dart';

/// The circular exactly as it was given to a student (the frozen copy), as a
/// PDF. Not for an uploaded file, which already is a file.
Uint8List circularIssuePdf(
  CircularIssue issue,
  String studentName, {
  Uint8List? logo,
  SchoolBio? school,
  PrintedSignature? registrar,
}) {
  final snap = issue.snapshot;
  if (snap == null) throw StateError('This circular is an uploaded file.');
  Map<String, dynamic>? map(Object? v) =>
      v == null ? null : Map<String, dynamic>.from(v as Map);
  final block = CircularClass.fromMap(map(snap['class'])!);
  final dates = map(snap['dates']);
  final balance = map(snap['balance']);
  return circularPdf(
    Circular(
      semester: issue.semester,
      title: snap['title'] as String? ?? '',
      status: CircularStatus.published,
      intro: snap['intro'] as String? ?? '',
      closing: snap['closing'] as String? ?? '',
      payment: CircularPayment.fromMap(
        map(snap['payment']) ?? const <String, dynamic>{},
      ),
    ),
    [block],
    dates: {if (dates != null) block.classKey: CircularDates.fromMap(dates)},
    logo: logo,
    school: school,
    registrar: registrar,
    studentName: studentName,
    paymentNumber: issue.paymentNumber,
    balance: balance == null ? null : CarriedBalance.fromMap(balance),
    bio: [
      for (final r in snap['bio'] as List? ?? const [])
        if (r is Map && r['label'] is String && r['value'] is String)
          (r['label'] as String, r['value'] as String),
    ],
    removed: {
      for (final h in snap['hidden'] as List? ?? const [])
        if (h is String) h,
    },
  );
}
