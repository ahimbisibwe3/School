import '../../../data/models/circular_class.dart';
import '../../../data/models/circular_class_for.dart';
import '../../../data/models/circular_receipt.dart';
import '../../../data/models/circular_requirement.dart';
import '../../../data/models/student_fee.dart';

/// One student on the requirements screen.
class ReceiptRow {
  final String paymentNumber;
  final String name;
  final String classLabel;

  /// What this student's class must bring.
  final List<CircularRequirement> required;
  final CircularReceipt? saved;

  const ReceiptRow({
    required this.paymentNumber,
    required this.name,
    required this.classLabel,
    required this.required,
    this.saved,
  });

  int get received => required.where((r) => saved?.has(r.id) ?? false).length;
  bool get complete => required.isNotEmpty && received == required.length;
}

enum ReceiptFilter {
  all('All'),
  missing('Something missing'),
  complete('All brought');

  final String label;
  const ReceiptFilter(this.label);
}

/// One row per student, from their newest fee record. Their class is the
/// one they move up to, else the one they are in (the Worker's rule, shared
/// through `circularKeysFor`). Students whose class is not on the circular, or
/// has no requirements, are left out.
List<ReceiptRow> receiptRows(
  List<StudentFee> fees,
  List<CircularClass> blocks,
  Map<String, CircularReceipt> saved,
) {
  final byKey = {for (final b in blocks) b.classKey: b};
  final newest = <String, StudentFee>{};
  for (final f in fees) {
    final have = newest[f.paymentNumber];
    if (have == null ||
        f.year * 10 + f.semester > have.year * 10 + have.semester) {
      newest[f.paymentNumber] = f;
    }
  }
  final rows = <ReceiptRow>[];
  for (final f in newest.values) {
    final keys = circularKeysFor(f.programType, f.year, f.semester);
    final key = keys.where(byKey.containsKey).firstOrNull;
    final block = key == null ? null : byKey[key];
    if (block == null || block.requirements.isEmpty) continue;
    rows.add(ReceiptRow(
      paymentNumber: f.paymentNumber,
      name: f.name,
      classLabel: block.label,
      required: block.requirements,
      saved: saved[f.paymentNumber],
    ));
  }
  return rows
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

List<ReceiptRow> filterReceiptRows(
  List<ReceiptRow> rows,
  String query,
  ReceiptFilter filter,
) {
  final q = query.trim().toLowerCase();
  return [
    for (final r in rows)
      if ((q.isEmpty ||
              r.name.toLowerCase().contains(q) ||
              r.paymentNumber.toLowerCase().contains(q)) &&
          switch (filter) {
            ReceiptFilter.all => true,
            ReceiptFilter.missing => !r.complete,
            ReceiptFilter.complete => r.complete,
          })
        r,
  ];
}
