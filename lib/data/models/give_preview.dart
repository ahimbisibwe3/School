import 'balance_suggestion.dart';
import 'carried_balance.dart';
import 'circular_class.dart';
import 'student_fee.dart';

/// One student about to be given a circular, and the balance from before it
/// will carry. [autoFilled] is true when that balance came from the records,
/// not from one the Bursar saved.
class GiveRow {
  final StudentFee fee;
  final CircularClass block;
  final CarriedBalance? balance;
  final bool autoFilled;
  final String? balanceFrom;

  const GiveRow({
    required this.fee,
    required this.block,
    this.balance,
    this.autoFilled = false,
    this.balanceFrom,
  });

  /// Anything carried from before.
  bool get hasArrears =>
      balance != null &&
      (balance!.tuitionBehind > 0 || balance!.requirementsBehind.isNotEmpty);
}

/// What "Give all" is about to do, worked out before anything is sent.
class GivePreview {
  final List<GiveRow> rows;

  const GivePreview(this.rows);

  /// One row per student: the newest record decides his class, and a student
  /// with several fee records is not counted twice.
  factory GivePreview.build({
    required Iterable<StudentFee> waiting,
    required CircularClass? Function(StudentFee fee) blockFor,
    required String semester,
    required Map<String, CarriedBalance> saved,
    required List<StudentFee> allFees,
    required Map<String, List<EarlierCircular>> earlier,
  }) {
    final newest = <String, StudentFee>{};
    for (final f in waiting) {
      final old = newest[f.paymentNumber];
      if (old == null ||
          f.year * 10 + f.semester > old.year * 10 + old.semester) {
        newest[f.paymentNumber] = f;
      }
    }
    final rows = <GiveRow>[];
    for (final fee in newest.values) {
      final block = blockFor(fee);
      if (block == null) continue;
      final kept = saved[fee.paymentNumber];
      if (kept != null) {
        rows.add(GiveRow(fee: fee, block: block, balance: kept));
        continue;
      }
      final hint = BalanceSuggestion.from(
        semester: semester,
        paymentNumber: fee.paymentNumber,
        block: block,
        fees: allFees,
        earlier: earlier[fee.paymentNumber] ?? const [],
      );
      rows.add(
        hint.hasRecords
            ? GiveRow(
                fee: fee,
                block: block,
                balance: hint.toBalance(semester, fee.paymentNumber),
                autoFilled: true,
                balanceFrom: hint.tuitionFrom,
              )
            : GiveRow(fee: fee, block: block),
      );
    }
    rows.sort((a, b) => a.fee.name.toLowerCase().compareTo(b.fee.name.toLowerCase()));
    return GivePreview(rows);
  }

  int get count => rows.length;

  /// The rows whose balance was filled in from the records: the ones to check.
  List<GiveRow> get autoFilled => [for (final r in rows) if (r.autoFilled && r.hasArrears) r];

  /// How many students each class block will go to, in block order.
  Map<CircularClass, int> get perClass {
    final byKey = <String, CircularClass>{};
    final counts = <String, int>{};
    for (final r in rows) {
      byKey[r.block.classKey] = r.block;
      counts[r.block.classKey] = (counts[r.block.classKey] ?? 0) + 1;
    }
    final keys = byKey.keys.toList()..sort();
    return {for (final k in keys) byKey[k]!: counts[k]!};
  }

  /// This semester's fees over everyone who will receive it.
  int get feesTotal => rows.fold(0, (sum, r) => sum + r.block.total);

  /// Tuition carried from before over everyone who will receive it.
  int get arrearsTotal =>
      rows.fold(0, (sum, r) => sum + (r.balance?.tuitionBehind ?? 0));
}
