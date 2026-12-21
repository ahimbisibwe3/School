import '../../../data/models/balance_suggestion.dart';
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

  /// What the records say is behind: offered when nothing is saved yet.
  final BalanceSuggestion? suggestion;

  const BalanceRow({
    required this.paymentNumber,
    required this.name,
    required this.latestBalance,
    this.saved,
    this.suggestion,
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
  Map<String, CarriedBalance> saved, {
  String semester = '',
  Map<String, List<EarlierCircular>> earlier = const {},
}) {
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
        suggestion: BalanceSuggestion.from(
          semester: semester,
          paymentNumber: f.paymentNumber,
          fees: fees,
          earlier: earlier[f.paymentNumber] ?? const [],
        ),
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
