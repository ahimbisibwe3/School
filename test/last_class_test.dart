import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/last_class.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('nothing is kept until a class is used', () async {
    expect(await LastClass.read('attendance'), isNull);
  });

  test('a class and unit are kept for the screen that used them', () async {
    await LastClass.save(
      'attendance',
      const LastClass(ProgramType.certificateNursing, 2, 1, 'unit9'),
    );
    final back = (await LastClass.read('attendance'))!;
    expect(back.track, ProgramType.certificateNursing);
    expect(back.year, 2);
    expect(back.semester, 1);
    expect(back.subjectId, 'unit9');
    expect(await LastClass.read('coursework'), isNull);
  });

  test('a class kept without a unit comes back without one', () async {
    await LastClass.save(
      'timetable',
      const LastClass(ProgramType.certificateNursing, 1, 2),
    );
    expect((await LastClass.read('timetable'))!.subjectId, isNull);
  });

  test('what is kept but is no longer a class is ignored', () async {
    SharedPreferences.setMockInitialValues({
      'last_class_attendance': '{"track":"gone","year":1,"semester":1}',
    });
    expect(await LastClass.read('attendance'), isNull);
  });
}
