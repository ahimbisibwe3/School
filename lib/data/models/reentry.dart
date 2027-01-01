import '../../core/constants/academic_structure.dart';
import 'intake.dart';
import 'student_record.dart';
import 'student_status.dart';

part 'reentry_movement_entry.dart';
part 'reentry_rules.dart';
part 'reentry_status.dart';
part 'reentry_movement_entry_to_map.dart';

/// Why a student is re-entered under a new record and admission number.
enum ReentryKind {
  pushback('Pushback', 'pushback'),
  returnFromLeave('Return from leave', 'returnFromLeave');

  final String label;

  /// What is stored in the movement history.
  final String wire;
  const ReentryKind(this.label, this.wire);

  /// The status a held student has before this kind of re-entry.
  StudentStatus get fromStatus => this == pushback
      ? StudentStatus.pushedBack
      : StudentStatus.onLeave;

  /// Null if [status] is not one that waits for re-entry.
  static ReentryKind? forStatus(StudentStatus status) {
    for (final k in values) {
      if (k.fromStatus == status) return k;
    }
    return null;
  }
}

/// What a movement history entry records.
enum MovementKind {
  pushback('Pushed back and re-entered'),
  returnFromLeave('Returned from leave'),
  transferOut('Transferred out'),
  termination('Course terminated');

  final String label;
  const MovementKind(this.label);

  static MovementKind? parse(Object? wire) {
    for (final k in values) {
      if (k.name == wire) return k;
    }
    return null;
  }
}
