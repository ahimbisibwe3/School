import 'admission.dart';

/// The application fee in UGX; the Worker charges the same amount.
const int kApplicationFeeUgx = 50000;

/// One line of the report: everything counted for one intake.
class AdmissionReportRow {
  final String intake;
  final int applied;
  final int admitted;
  final int rejected;
  final int contacted;
  final int newlyArrived;
  final int interviewed;
  final int feesConfirmed;
  final int feesWaiting;

  const AdmissionReportRow({
    required this.intake,
    required this.applied,
    required this.admitted,
    required this.rejected,
    required this.contacted,
    required this.newlyArrived,
    required this.interviewed,
    required this.feesConfirmed,
    required this.feesWaiting,
  });

  /// Fees the Bursar has confirmed, in UGX.
  int get feesCollected => feesConfirmed * kApplicationFeeUgx;

  /// Share of applicants admitted, 0 to 100.
  int get admittedPercent =>
      applied == 0 ? 0 : (admitted * 100 / applied).round();
}

/// Counts applications per intake, plus a total line. Newest-named intake
/// last in sort order; blanks are grouped as "No intake".
List<AdmissionReportRow> admissionReport(List<AdmissionRecord> records) {
  final groups = <String, List<AdmissionRecord>>{};
  for (final r in records) {
    groups.putIfAbsent(r.intake.isEmpty ? 'No intake' : r.intake, () => []).add(r);
  }
  AdmissionReportRow row(String name, List<AdmissionRecord> list) {
    int count(bool Function(AdmissionRecord) test) => list.where(test).length;
    return AdmissionReportRow(
      intake: name,
      applied: list.length,
      admitted: count((r) => r.stage == 'admitted'),
      rejected: count((r) => r.stage == 'rejected'),
      contacted: count((r) => r.stage == 'contacted'),
      newlyArrived: count((r) => r.stage == 'new'),
      interviewed: count((r) => r.interviewResult.isNotEmpty),
      feesConfirmed: count((r) => r.paymentStatus == 'confirmed'),
      feesWaiting: count((r) => r.paymentStatus == 'awaiting'),
    );
  }

  final names = groups.keys.toList()..sort();
  return [
    for (final n in names) row(n, groups[n]!),
    if (names.length > 1) row('All intakes', records),
  ];
}

/// How many applicants put each programme first, most popular first.
List<({String programme, int count})> firstChoices(
    List<AdmissionRecord> records) {
  final counts = <String, int>{};
  for (final r in records) {
    if (r.programmes.isNotEmpty) {
      counts.update(r.programmes.first, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final list = [for (final e in counts.entries) (programme: e.key, count: e.value)]
    ..sort((a, b) => b.count.compareTo(a.count));
  return list;
}
