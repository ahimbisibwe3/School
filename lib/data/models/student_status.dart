/// Student status; Registrar sets it. Never deleted.
enum StudentStatus {
  active('Active', 'Set active'),
  suspended('Suspended', 'Suspend'),
  courseTerminated('Course terminated', 'Terminate course'),
  pushedBack('Pushed back', 'Push back'),
  retake('Retake', 'Retake'),
  graduated('Graduated', 'Mark graduated'),
  archived('Archived', 'Archive'),
  onLeave('On leave', 'Put on leave'),
  completedCourse('Completed course', 'Mark course completed'),
  transferredOut('Transferred out', 'Mark transferred out');

  /// Shown on the student's row.
  final String label;

  /// The Registrar's menu entry that sets this status.
  final String action;

  const StudentStatus(this.label, this.action);

  /// Only these may sign in and appear in class lists.
  bool get isEnrolled =>
      this == active || this == pushedBack || this == retake;

  /// Moves up a semester when the next one starts. Every other status is held
  /// where it is (pushed back, on leave, completed, transferred out,
  /// terminated, and so on).
  bool get movesUpAtRollover => this == active;

  /// Needs the Registrar to record something: the UHPAB letter reference of a
  /// transfer out, or the reason and length of a leave.
  bool get needsDetails => this == transferredOut || this == onLeave;

  /// 'terminated' -> courseTerminated; unknown -> suspended.
  static StudentStatus parse(String? value) {
    if (value == null) return StudentStatus.active;
    if (value == 'terminated') return StudentStatus.courseTerminated;
    for (final s in StudentStatus.values) {
      if (s.name == value) return s;
    }
    return StudentStatus.suspended;
  }
}
