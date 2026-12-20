import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/data/models/circular_class_for.dart';

void main() {
  test('a student moves up to the next semester, own class as the fallback', () {
    expect(circularKeysFor(ProgramType.certificateNursing, 1, 1),
        ['certificateNursing_Y1S2', 'certificateNursing_Y1S1']);
    expect(circularKeysFor(ProgramType.certificateNursing, 1, 2),
        ['certificateNursing_Y2S1', 'certificateNursing_Y1S2']);
  });

  test('the last semester of the last year has only its own class', () {
    final last = kTrackDefinitions[ProgramType.certificateNursing]!;
    final y = last.totalYears;
    final s = last.semestersInYear(y);
    expect(circularKeysFor(ProgramType.certificateNursing, y, s).length, 1);
  });
}
