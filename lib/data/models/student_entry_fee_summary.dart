part of 'student_entry.dart';

/// What `fee_status` holds for one person: tuition status per semester
/// (`Y1S2` -> status name). No amounts, no payment code.
class FeeSummary {
  final Map<String, String> statuses;
  const FeeSummary({this.statuses = const {}});

  factory FeeSummary.fromMap(Map<String, dynamic>? data) => FeeSummary(
        statuses: Map<String, String>.from((data?['statuses'] as Map?) ?? const {}),
      );

  bool sameAs(FeeSummary other) {
    if (statuses.length != other.statuses.length) return false;
    for (final e in statuses.entries) {
      if (other.statuses[e.key] != e.value) return false;
    }
    return true;
  }
}
