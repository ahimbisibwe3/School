import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/student_entry.dart';
import 'package:school_app/data/services/graduation_check.dart';

void main() {
  test('no fee record blocks graduation', () {
    expect(feeBlocker(const FeeSummary()), startsWith('No fee record'));
  });

  test('all cleared passes', () {
    expect(feeBlocker(const FeeSummary(statuses: {'Y1S1': 'cleared'})), isNull);
  });

  test('unpaid semesters are named', () {
    expect(
      feeBlocker(const FeeSummary(
          statuses: {'Y2S1': 'partlyPaid', 'Y1S1': 'cleared', 'Y1S2': 'notPaid'})),
      'Tuition balance is not zero: Year 1, Semester 2; Year 2, Semester 1.',
    );
  });
}
