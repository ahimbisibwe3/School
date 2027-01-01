import 'dart:typed_data';
import '../../data/models/carried_balance.dart';
import '../../data/models/circular.dart';
import '../../data/models/circular_class.dart';
import '../../data/models/circular_dates.dart';
import '../../data/models/circular_view.dart';
import '../../data/models/school_bio.dart';
import 'result_pdf.dart';

/// The circular a student was given, as a PDF for him to keep or print: his
/// own class, his reporting dates and his own balance from before.
Uint8List circularViewPdf(
  CircularView view, {
  String? code,
  Uint8List? logo,
  SchoolBio? school,
  PrintedSignature? registrar,
}) {
  final key = CircularClass.parseKey(view.classKey);
  if (key == null) throw StateError('This circular has no class.');
  final b = view.balance;
  final r = view.reporting;
  return circularPdf(
    Circular(
      semester: view.semester,
      title: view.title,
      status: CircularStatus.published,
      intro: view.intro,
      closing: view.closing,
      payment: view.payment,
    ),
    [
      CircularClass(
        programType: key.type,
        year: key.year,
        semester: key.semester,
        label: view.classLabel,
        lines: view.lines,
        plan: view.plan,
        requirements: view.requirements,
        savedTotal: view.total,
      ),
    ],
    dates: {
      if (r != null)
        view.classKey: CircularDates(
          reportingDate: r.date,
          reportingTime: r.time,
          note: r.note,
          signedName: r.signedName,
          signedPosition: r.signedPosition,
        ),
    },
    logo: logo,
    school: school,
    registrar: registrar,
    studentName: view.studentName,
    bio: view.bio,
    removed: view.removed,
    paymentNumber: code,
    balance: b == null
        ? null
        : CarriedBalance(
            semester: view.semester,
            paymentNumber: code ?? '',
            tuitionClear: b.tuitionClear,
            tuitionBehind: b.tuitionBehind,
            requirementsClear: b.requirementsClear,
            requirementsBehind: b.requirementsBehind,
          ),
  );
}
