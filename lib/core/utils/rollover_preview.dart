import '../../data/models/student_record.dart';
import '../../data/models/student_status.dart';
import '../constants/academic_structure.dart';

/// Why a student does not move up when the next semester starts.
enum HoldReason {
  lastSemester('in their last semester'),
  pushedBack('pushed back'),
  onLeave('on leave'),
  completedCourse('completed their course'),
  transferredOut('transferred out'),
  courseTerminated('terminated'),
  retake('on retake'),
  suspended('suspended');

  final String label;
  const HoldReason(this.label);

  /// Null for statuses that are old records, not held students.
  static HoldReason? forStatus(StudentStatus status) => switch (status) {
        StudentStatus.pushedBack => pushedBack,
        StudentStatus.onLeave => onLeave,
        StudentStatus.completedCourse => completedCourse,
        StudentStatus.transferredOut => transferredOut,
        StudentStatus.courseTerminated => courseTerminated,
        StudentStatus.retake => retake,
        StudentStatus.suspended => suspended,
        _ => null,
      };
}

/// What the rollover will do, so the Registrar can set holds first: "N will
/// move up, M held, and why". Mirrors worker/src/rollover.js; keep the two in
/// step.
class RolloverPreview {
  final int moving;
  final Map<HoldReason, int> held;

  const RolloverPreview({required this.moving, required this.held});

  int get heldTotal => held.values.fold(0, (a, b) => a + b);

  /// Where a student at [year] and [semester] of [type] goes next:
  /// `moves`, `last` (stays), or `invalid` (a place the track does not have;
  /// the Worker never moves these).
  static RolloverStep stepFor(ProgramType type, int year, int semester) {
    final counts = kTrackDefinitions[type]?.semestersPerYear;
    if (counts == null) return RolloverStep.invalid;
    final inYear = counts[year];
    if (inYear == null || semester < 1 || semester > inYear) {
      return RolloverStep.invalid;
    }
    if (semester < inYear) return RolloverStep.moves;
    return year < counts.length ? RolloverStep.moves : RolloverStep.last;
  }

  factory RolloverPreview.of(Iterable<StudentRecord> students) {
    var moving = 0;
    final counts = <HoldReason, int>{};
    void hold(HoldReason reason) => counts[reason] = (counts[reason] ?? 0) + 1;

    for (final s in students) {
      if (s.status.movesUpAtRollover) {
        switch (stepFor(s.programType, s.year, s.semester)) {
          case RolloverStep.moves:
            moving++;
          case RolloverStep.last:
            hold(HoldReason.lastSemester);
          case RolloverStep.invalid:
            break;
        }
      } else {
        final reason = HoldReason.forStatus(s.status);
        if (reason != null) hold(reason);
      }
    }
    // Reasons in a steady order, whatever order students arrive in.
    return RolloverPreview(
      moving: moving,
      held: {
        for (final r in HoldReason.values)
          if (counts.containsKey(r)) r: counts[r]!,
      },
    );
  }
}

enum RolloverStep { moves, last, invalid }
