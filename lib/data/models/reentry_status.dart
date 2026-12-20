part of 'reentry.dart';

/// The result of [ReentryRules.statusOf].
class ReentryStatus {
  final ReentryState state;
  final ReentryKind? kind;

  /// The whole set that does not exist yet, when [state] is pending.
  final int? missingSet;

  /// The intake to join, when it is known.
  final Intake? intake;

  const ReentryStatus._(this.state, this.kind, this.missingSet, this.intake);
  const ReentryStatus.notHeld() : this._(ReentryState.notHeld, null, null, null);
  const ReentryStatus.needsSet(ReentryKind kind)
      : this._(ReentryState.needsSet, kind, null, null);
  const ReentryStatus.pending(ReentryKind kind, int missing)
      : this._(ReentryState.pending, kind, missing, null);
  const ReentryStatus.ready(ReentryKind kind, Intake? intake)
      : this._(ReentryState.ready, kind, null, intake);

  bool get canReenter => state == ReentryState.ready;

  /// Shown on the pending list.
  String get note {
    switch (state) {
      case ReentryState.notHeld:
        return 'Not waiting for re-entry.';
      case ReentryState.needsSet:
        return 'Type this student\'s set first.';
      case ReentryState.pending:
        return 'Waiting: Set $missingSet has not been entered yet.';
      case ReentryState.ready:
        return intake == null
            ? 'Ready: choose the intake.'
            : 'Ready: joins ${intake!.label}.';
    }
  }
}
