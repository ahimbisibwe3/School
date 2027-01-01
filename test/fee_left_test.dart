import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/student_fee.dart';
import 'package:school_app/data/repositories/fee_repository.dart';

StudentFee _fee(String number, String admission) => StudentFee(
      id: StudentFee.idFor(number, 1, 1),
      paymentNumber: number,
      admissionNumber: admission,
      name: 'Student $number',
      programType: ProgramType.certificateNursing,
      year: 1,
      semester: 1,
      tuition: 1000,
      paid: 0,
    );

void main() {
  test('a terminated student\'s fee records are left out, the rest stay', () {
    final fees = [_fee('AAAA', 'N1'), _fee('BBBB', 'N2'), _fee('CCCC', 'N3')];
    final kept = FeeRepository.withoutLeft(fees, {'N2'});
    expect(kept.map((f) => f.paymentNumber), ['AAAA', 'CCCC']);
  });

  test('a record with no admission number yet is never hidden', () {
    final fees = [_fee('AAAA', ''), _fee('BBBB', 'N2')];
    expect(FeeRepository.withoutLeft(fees, {'N2'}).map((f) => f.paymentNumber),
        ['AAAA']);
  });

  test('nothing is hidden when nobody has left', () {
    final fees = [_fee('AAAA', 'N1')];
    expect(FeeRepository.withoutLeft(fees, <String>{}), fees);
  });
}
