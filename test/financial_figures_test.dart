import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/data/models/financial_figures.dart';
import 'package:configsch_mobile_app/data/models/student_fee.dart';

StudentFee _fee(String number, int semester, int tuition, int paid) =>
    StudentFee(
      id: StudentFee.idFor(number, 1, semester),
      paymentNumber: number,
      studentNumber: '',
      name: 'Student $number',
      programType: ProgramType.certificateNursing,
      year: 1,
      semester: semester,
      tuition: tuition,
      paid: paid,
    );

void main() {
  test('totals tuition, and an overpayment does not hide what is owed', () {
    final f = FinancialFigures.figures([
      _fee('AAAA', 1, 1000, 1200),
      _fee('AAAA', 2, 1000, 400),
      _fee('BBBB', 1, 1000, 0),
    ]);
    final track = kTrackDefinitions[ProgramType.certificateNursing]!.label;
    expect(f['Fee records'], 3);
    expect(f['Students billed'], 2);
    expect(f['Tuition billed (UGX)'], 3000);
    expect(f['Paid (UGX)'], 1600);
    expect(f['Outstanding (UGX)'], 1600);
    expect(f['Overpaid (UGX)'], 200);
    expect(f['Records cleared'], 1);
    expect(f['Records with a balance due'], 1);
    expect(f['Records not paid'], 1);
    expect(f['Outstanding, $track (UGX)'], 1600);
  });

  test('no records gives zeros', () {
    final f = FinancialFigures.figures([]);
    expect(f['Fee records'], 0);
    expect(f['Outstanding (UGX)'], 0);
  });
}
