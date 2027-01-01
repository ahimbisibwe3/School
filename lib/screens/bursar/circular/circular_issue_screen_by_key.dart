part of 'circular_issue_screen.dart';

extension _CircularIssueScreenStateByKey on _CircularIssueScreenState {
  CircularClass? _byKey(String? key, List<CircularClass> classes) {
    for (final c in classes) {
      if (c.classKey == key) return c;
    }
    return null;
  }

  /// The class the student moves up to, else the one he is in.
  CircularClass? _usualFor(StudentFee fee, List<CircularClass> classes) {
    for (final key in circularKeysFor(
      fee.programType,
      fee.year,
      fee.semester,
    )) {
      final c = _byKey(key, classes);
      if (c != null) return c;
    }
    return null;
  }

  /// The Bursar's choice, else the class already given, else the usual one.
  CircularClass? _blockFor(
    StudentFee fee,
    List<CircularClass> classes, [
    CircularIssue? issue,
  ]) =>
      _byKey(_chosen[fee.paymentNumber], classes) ??
      _byKey(issue?.classKey, classes) ??
      _usualFor(fee, classes);
}
