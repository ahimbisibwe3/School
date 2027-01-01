part of 'result_pdf.dart';

/// A set's circular. Every class now shares one fee table, so this is the
/// same letter as [circularPdf]; it stays so existing callers keep working.
Uint8List circularSetPdf(
  Circular circular,
  List<CircularClass> blocks, {
  Map<String, CircularDates> dates = const {},
  Uint8List? logo,
  String schoolName = 'configsch',
  SchoolBio? school,
  PrintedSignature? registrar,
}) =>
    circularPdf(
      circular,
      blocks,
      dates: dates,
      logo: logo,
      schoolName: schoolName,
      school: school,
      registrar: registrar,
    );
