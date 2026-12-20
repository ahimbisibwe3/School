import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/core/utils/rollover_preview.dart';
import 'package:configsch_mobile_app/data/models/student_record.dart';
import 'package:configsch_mobile_app/data/models/student_status.dart';

StudentRecord student(
  String id, {
  ProgramType type = ProgramType.certificateNursing,
  int year = 1,
  int semester = 1,
  StudentStatus status = StudentStatus.active,
}) =>
    StudentRecord(
      id: id,
      studentNumber: 'ADM-JAN26-CN-$id',
      name: 'Student $id',
      programType: type,
      year: year,
      semester: semester,
      status: status,
      admittedAt: DateTime(2026, 1, 5),
    );

void main() {
  group('RolloverPreview.stepFor', () {
    test('moves up within a year and across years', () {
      expect(
        RolloverPreview.stepFor(ProgramType.certificateNursing, 1, 1),
        RolloverStep.moves,
      );
      expect(
        RolloverPreview.stepFor(ProgramType.certificateNursing, 2, 2),
        RolloverStep.moves,
      );
      expect(
        RolloverPreview.stepFor(ProgramType.diplomaDirectNursing, 3, 1),
        RolloverStep.moves,
      );
    });

    test('stays in the last semester of every track', () {
      expect(
        RolloverPreview.stepFor(ProgramType.certificateNursing, 3, 1),
        RolloverStep.last,
      );
      expect(
        RolloverPreview.stepFor(ProgramType.certificateMidwifery, 3, 1),
        RolloverStep.last,
      );
      expect(
        RolloverPreview.stepFor(ProgramType.diplomaDirectNursing, 3, 2),
        RolloverStep.last,
      );
      expect(
        RolloverPreview.stepFor(ProgramType.diplomaExtensionNursing, 2, 1),
        RolloverStep.last,
      );
    });

    test('never moves a place the track does not have', () {
      expect(
        RolloverPreview.stepFor(ProgramType.certificateNursing, 4, 1),
        RolloverStep.invalid,
      );
      expect(
        RolloverPreview.stepFor(ProgramType.certificateNursing, 3, 2),
        RolloverStep.invalid,
      );
      expect(
        RolloverPreview.stepFor(ProgramType.certificateNursing, 1, 0),
        RolloverStep.invalid,
      );
    });

    test('agrees with the track table: every semester but the last moves', () {
      for (final track in kAllTracks) {
        var last = 0;
        for (final entry in track.semestersPerYear.entries) {
          for (var sem = 1; sem <= entry.value; sem++) {
            final step =
                RolloverPreview.stepFor(track.type, entry.key, sem);
            if (step == RolloverStep.last) last++;
            expect(step, isNot(RolloverStep.invalid));
          }
        }
        expect(last, 1, reason: track.label);
      }
    });
  });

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
