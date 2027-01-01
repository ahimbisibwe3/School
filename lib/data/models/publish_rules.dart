import '../../core/constants/academic_structure.dart';
import '../../core/constants/track_rules.dart';
import 'lifecycle_log.dart';
import 'student_status.dart';
import 'uhpab_attempt.dart';
import 'uhpab_registration.dart';

part 'publish_rules_publish_outcome.dart';
part 'publish_rules_evaluate_publish.dart';
part 'publish_rules_publish_plan.dart';

/// Papers still to be passed, from any semester, that push a student back.
/// With one practical among them, a single paper does.
const int kPushbackPapers = 3;

/// What publishing does to a student's status.
enum PublishChange {
  none('No change', null, null),
  pushback('Pushed back', StudentStatus.pushedBack, LogKind.pushback),
  termination(
    'Course terminated',
    StudentStatus.courseTerminated,
    LogKind.termination,
  ),
  completed('Completed course', StudentStatus.completedCourse, LogKind.completed),
  retake('Retake', StudentStatus.retake, LogKind.retake);

  final String label;
  final StudentStatus? status;
  final LogKind? logKind;
  const PublishChange(this.label, this.status, this.logKind);
}

/// One student with a registration for the semester being published.
class PublishStudent {
  /// The student record's ID.
  final String id;
  final String personId;
  final String admissionNumber;
  final String name;
  final ProgramType programType;
  final StudentStatus status;
  final UhpabRegistration registration;

  /// The person's ledger, with old marks read as attempt 1.
  final AttemptsLedger ledger;

  /// Subjects marked practical; a retake in one is always a pushback.
  final Set<String> practicalIds;

  const PublishStudent({
    required this.id,
    required this.personId,
    required this.admissionNumber,
    required this.name,
    required this.programType,
    required this.status,
    required this.registration,
    required this.ledger,
    this.practicalIds = const {},
  });
}
