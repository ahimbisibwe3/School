import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/tutor_grouping.dart';

void main() {
  test('no tutors gives no groups', () {
    expect(groupTutors(const [], const [], const []), isEmpty);
  });
}
