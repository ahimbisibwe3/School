part of 'uhpab_attempt.dart';

/// How one UHPAB sitting of a paper went.
enum SittingOutcome {
  pass('Pass'),
  fail('Fail'),
  missed('Missed');

  final String label;
  const SittingOutcome(this.label);

  static SittingOutcome? parse(Object? wire) {
    for (final o in values) {
      if (o.name == wire) return o;
    }
    return null;
  }

  /// A missed paper is not a failure and uses no attempt.
  bool get usesAttempt => this != missed;
}

/// Failed attempts on one paper that end the student's course (applied when
/// results are published).
const int kFailedAttemptsLimit = 3;
