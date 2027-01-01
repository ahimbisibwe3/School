part of 'circular_class.dart';

const _maxAmount = 100000000;

extension CircularClassCheck on CircularClass {
  /// What is wrong with this block, in plain words. Empty when it can be saved.
  /// The rules only bound the sizes; each line is checked here.
  List<String> get problems {
    final found = <String>[];
    if (year < 1 || year > 3 || semester < 1 || semester > 2) {
      found.add('Choose a year from 1 to 3 and semester 1 or 2.');
    }
    if (label.trim().isEmpty || label.length > 40) {
      found.add('Give the class a heading of up to 40 letters.');
    }
    if (lines.isEmpty || lines.length > 30) {
      found.add('A class needs 1 to 30 fee lines.');
    }
    for (final line in lines) {
      if (line.name.trim().isEmpty || line.name.length > 60) {
        found.add('Every fee line needs a name of up to 60 letters.');
        break;
      }
    }
    if (lines.any((l) => l.amount < 0)) {
      found.add('A fee line cannot be negative.');
    }
    if (total > _maxAmount) found.add('The total is too large.');
    if (savedTotal != null && savedTotal != total) {
      found.add('The saved total $savedTotal differs from the lines $total.');
    }
    return [...found, ..._planProblems, ..._requirementProblems];
  }

  List<String> get _planProblems {
    final found = <String>[];
    if (plan.startMinimum < 0 || plan.startMinimum > total) {
      found.add('The minimum at the start must be from 0 to the total.');
    }
    if (plan.instalments.length > 6) {
      found.add('Use at most 6 instalments.');
    }
    for (final i in plan.instalments) {
      if (i.amount <= 0 || !isRealDay(i.due)) {
        found.add('Every instalment needs an amount and a real date.');
        break;
      }
    }
    for (var k = 1; k < plan.instalments.length; k++) {
      final before = plan.instalments[k - 1].due;
      final after = plan.instalments[k].due;
      if (isRealDay(before) && isRealDay(after) && after.compareTo(before) <= 0) {
        found.add('Each instalment date must come after the one before it.');
        break;
      }
    }
    if (plan.scheduled > total) {
      found.add('The minimum and instalments add up to more than the total.');
    }
    if (plan.clearBy.length > 200) found.add('"Clear by" is too long.');
    return found;
  }

  List<String> get _requirementProblems {
    final found = <String>[];
    if (requirements.length > 40) found.add('Use at most 40 requirements.');
    final ids = requirements.map((r) => r.id).toSet();
    if (ids.length != requirements.length || ids.contains('')) {
      found.add('Every requirement needs its own id.');
    }
    if (requirements.any((r) => r.name.trim().isEmpty)) {
      found.add('Every requirement needs a name.');
    }
    return found;
  }
}
