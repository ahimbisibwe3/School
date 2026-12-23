part of 'publish_rules.dart';

/// What publishing would do for one student.
class PublishOutcome {
  final PublishStudent student;

  /// Registered papers with no result: added to the ledger as missed (and
  /// published with it). A missed paper uses no attempt.
  final List<UhpabAttempt> missed;

  /// Stored entries of this sitting that are still unpublished.
  final List<UhpabAttempt> toPublish;

  /// The status change; [PublishChange.none] if the student is not enrolled
  /// or already has that status.
  final PublishChange change;

  /// Why [change] happens.
  final String? reason;

  /// Papers still to be passed after this sitting, carried as retakes.
  final int retakesCarried;

  const PublishOutcome({
    required this.student,
    required this.missed,
    required this.toPublish,
    required this.change,
    required this.reason,
    required this.retakesCarried,
  });

  bool get hasWork =>
      missed.isNotEmpty || toPublish.isNotEmpty || change != PublishChange.none;

  /// Every automatic change, each with its reason.
  List<LifecycleLogEntry> logEntries(String semesterKey) => [
        for (final m in missed)
          LifecycleLogEntry(
            kind: LogKind.missed,
            personId: student.personId,
            admissionNumber: student.admissionNumber,
            studentName: student.name,
            semesterKey: semesterKey,
            reason: '${m.subjectName} was registered but has no result, so it '
                'is missed. It uses no attempt and is carried as a retake.',
          ),
        if (change.logKind != null)
          LifecycleLogEntry(
            kind: change.logKind!,
            personId: student.personId,
            admissionNumber: student.admissionNumber,
            studentName: student.name,
            semesterKey: semesterKey,
            reason: reason!,
          ),
      ];
}
