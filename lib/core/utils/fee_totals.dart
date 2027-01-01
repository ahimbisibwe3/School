import '../../data/models/student_fee.dart';

/// Tuition and money paid over several semesters of one student.
({int tuition, int paid, int balance}) feeTotals(List<StudentFee> records) {
  final tuition = records.fold<int>(0, (sum, f) => sum + f.demand);
  final paid = records.fold<int>(0, (sum, f) => sum + f.paid);
  return (tuition: tuition, paid: paid, balance: tuition - paid);
}

/// Earlier semesters (before [year], [semester]) that still have a balance,
/// oldest first. They stay payable on their own records.
List<StudentFee> owingBefore(List<StudentFee> records, int? year, int? semester) {
  if (year == null || semester == null) return const [];
  return [
    for (final f in records)
      if ((f.year < year || (f.year == year && f.semester < semester)) &&
          f.balance > 0)
        f,
  ]..sort((a, b) => a.year != b.year
      ? a.year.compareTo(b.year)
      : a.semester.compareTo(b.semester));
}
