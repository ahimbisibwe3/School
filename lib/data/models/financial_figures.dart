import '../../core/constants/academic_structure.dart';
import 'student_fee.dart';

/// The figures of a financial report. Totals and counts only: no names, no
/// admission numbers and no payment codes leave the Bursar's records.
class FinancialFigures {
  FinancialFigures._();

  /// [fees] is every tuition record (one per student per semester), counted as
  /// it stands now. Amounts are whole UGX. An overpayment never reduces what
  /// others still owe.
  static Map<String, int> figures(List<StudentFee> fees) {
    var billed = 0;
    var paid = 0;
    var outstanding = 0;
    var overpaid = 0;
    final owing = <ProgramType, int>{};
    for (final f in fees) {
      billed += f.demand;
      paid += f.paid;
      if (f.balance > 0) {
        outstanding += f.balance;
        owing[f.programType] = (owing[f.programType] ?? 0) + f.balance;
      } else {
        overpaid -= f.balance;
      }
    }
    int withStatus(FeeStatus s) => fees.where((f) => f.status == s).length;

    return {
      'Fee records': fees.length,
      'Students billed': {for (final f in fees) f.paymentNumber}.length,
      'Tuition billed (UGX)': billed,
      'Paid (UGX)': paid,
      'Outstanding (UGX)': outstanding,
      'Overpaid (UGX)': overpaid,
      'Records cleared': withStatus(FeeStatus.cleared),
      'Records with a balance due': withStatus(FeeStatus.partlyPaid),
      'Records not paid': withStatus(FeeStatus.notPaid),
      for (final track in ProgramType.values)
        if (owing.containsKey(track))
          'Outstanding, ${kTrackDefinitions[track]!.label} (UGX)':
              owing[track]!,
    };
  }
}
