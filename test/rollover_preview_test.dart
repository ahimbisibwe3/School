// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/rollover_preview.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';
import 'rollover_preview_helpers.dart';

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
}
