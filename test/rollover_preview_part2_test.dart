// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/rollover_preview.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';
import 'rollover_preview_helpers.dart';

void main() {
  group('RolloverPreview.of', () {
    test('counts who moves and who is held, with the reason', () {
      final preview = RolloverPreview.of([
        student('1'),
        student('2', year: 1, semester: 2),
        student('3', status: StudentStatus.pushedBack),
        student('4', status: StudentStatus.pushedBack),
        student('5', status: StudentStatus.onLeave),
        student('6', status: StudentStatus.transferredOut),
        student('7', status: StudentStatus.completedCourse),
        student('8', status: StudentStatus.courseTerminated),
        student('9', year: 3),
        student('10', status: StudentStatus.archived),
        student('11', status: StudentStatus.graduated),
      ]);
      expect(preview.moving, 2);
      expect(preview.held, {
        HoldReason.lastSemester: 1,
        HoldReason.pushedBack: 2,
        HoldReason.onLeave: 1,
        HoldReason.completedCourse: 1,
        HoldReason.transferredOut: 1,
        HoldReason.courseTerminated: 1,
      });
      expect(preview.heldTotal, 7);
    });

    test('lists reasons in a steady order', () {
      final preview = RolloverPreview.of([
        student('1', status: StudentStatus.suspended),
        student('2', status: StudentStatus.onLeave),
        student('3', status: StudentStatus.pushedBack),
      ]);
      expect(preview.held.keys.toList(), [
        HoldReason.pushedBack,
        HoldReason.onLeave,
        HoldReason.suspended,
      ]);
    });

    test('an empty school has nobody to move', () {
      final preview = RolloverPreview.of(const []);
      expect(preview.moving, 0);
      expect(preview.held, isEmpty);
    });

    test('every held status has a reason; archived and graduated do not', () {
      for (final status in StudentStatus.values) {
        if (status.movesUpAtRollover) continue;
        final reason = HoldReason.forStatus(status);
        if (status == StudentStatus.archived ||
            status == StudentStatus.graduated) {
          expect(reason, isNull, reason: status.name);
        } else {
          expect(reason, isNotNull, reason: status.name);
        }
      }
    });
  });
}
