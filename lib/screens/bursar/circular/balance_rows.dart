import '../../../data/models/carried_balance.dart';
import '../../../data/models/student_fee.dart';

/// One student on the balances screen.
class BalanceRow {
  final String paymentNumber;
  final String name;

  /// The balance on the student's newest fee record: a hint for what is
  /// still owed from before, never saved on its own.
  final int latestBalance;
  final CarriedBalance? saved;

  const BalanceRow({
    required this.paymentNumber,
    required this.name,
    required this.latestBalance,
    this.saved,
  });
}

enum BalanceFilter {
  all('All'),
  notSet('Not set'),
  behind('Something behind'),
  clear('Nothing behind');

  final String label;
  const BalanceFilter(this.label);
}

/// One row per payment code, by name. The newest record (highest year, then
/// semester) gives the name and the balance hint.
List<BalanceRow> balanceRows(
  List<StudentFee> fees,
  Map<String, CarriedBalance> saved,
) {
  final newest = <String, StudentFee>{};
  for (final f in fees) {
    final have = newest[f.paymentNumber];
    if (have == null ||
        f.year * 10 + f.semester > have.year * 10 + have.semester) {
      newest[f.paymentNumber] = f;
    }
  }
  return [
    for (final f in newest.values)
      BalanceRow(
        paymentNumber: f.paymentNumber,
        name: f.name,
        latestBalance: f.balance,
        saved: saved[f.paymentNumber],
      ),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

List<BalanceRow> filterRows(
  List<BalanceRow> rows,
  String query,
  BalanceFilter filter,
) {
  final q = query.trim().toLowerCase();
  return [
    for (final r in rows)
      if ((q.isEmpty ||
              r.name.toLowerCase().contains(q) ||
              r.paymentNumber.toLowerCase().contains(q)) &&
          switch (filter) {
            BalanceFilter.all => true,
            BalanceFilter.notSet => r.saved == null,
            BalanceFilter.behind => r.saved != null && !r.saved!.isClear,
            BalanceFilter.clear => r.saved != null && r.saved!.isClear,
          })
        r,
  ];
}

/// What "tick all" saves: nothing behind, for students with nothing saved
/// yet. A balance already entered is never overwritten.
List<CarriedBalance> tickAll(String semester, List<BalanceRow> rows) => [
  for (final r in rows)
    if (r.saved == null) CarriedBalance.clear(semester, r.paymentNumber),
];
