import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/core/utils/fee_slip_pdf.dart';
import 'package:configsch_mobile_app/core/utils/fee_slips.dart';
import 'package:configsch_mobile_app/data/models/fee_view.dart';
import 'package:configsch_mobile_app/data/models/student_fee.dart';

const _fee = StudentFee(
  id: 'PN12345_Y1S1',
  paymentNumber: 'PN12345',
  studentNumber: '',
  name: 'Mary Achieng',
  programType: ProgramType.certificateNursing,
  year: 1,
  semester: 1,
  tuition: 1000,
  broughtForward: 200,
  paid: 700,
);

FeePayment _pay(int amount, DateTime paid, {SlipPerson? by, SlipPerson? prep}) =>
    FeePayment(
      amount: amount,
      method: PaymentMethod.bank,
      reference: 'R$amount',
      paidAt: paid,
      recordedBy: by,
      preparedBy: prep,
    );

void main() {
  final early = _pay(400, DateTime(2026, 1, 5));
  final late = _pay(300, DateTime(2026, 2, 5));
  final view = FeeView(_fee, [late, early]); // newest first, as listed

  test('the balance after a payment counts only payments up to it', () {
    expect(balanceAfter(_fee, view.payments, early), 800);
    expect(balanceAfter(_fee, view.payments, late), 500);
  });

  test('a receipt names who recorded it; an assistant adds the verifier', () {
    const boss = SlipPerson(name: 'Grace Namuli', position: 'bursar');
    const aide = SlipPerson(name: 'Peter Okello', position: 'bursarAssistant');
    final direct = receiptLines(view, _pay(400, DateTime(2026, 1, 5), by: boss),
        null, DateTime(2026, 3, 1));
    expect(direct.any((l) => l.text.startsWith('Recorded by: GN')), isTrue);
    final assisted = receiptLines(
        view, _pay(400, DateTime(2026, 1, 5), by: boss, prep: aide), null,
        DateTime(2026, 3, 1));
    expect(assisted.any((l) => l.text.startsWith('Prepared by: PO')), isTrue);
    expect(assisted.any((l) => l.text.startsWith('Verified by: GN')), isTrue);
    expect(assisted.any((l) => l.text.contains('Bursar assistant')), isTrue);
  });

  test('the statement lists payments oldest first with the balance', () {
    final text = statementLines(view, null, DateTime(2026, 3, 1))
        .map((l) => l.text)
        .join('\n');
    expect(text.indexOf('R400') < text.indexOf('R300'), isTrue);
    expect(text, contains('Total due: UGX 1,200'));
    expect(text, contains('Balance: UGX 500'));
  });

  test('a correction gets no receipt page in the combined file', () {
    final fix = FeePayment(
      amount: -100,
      method: PaymentMethod.correction,
      reference: 'Entered twice',
      paidAt: DateTime(2026, 2, 6),
    );
    final lines = everything(
        FeeView(_fee, [early, fix]), null, DateTime(2026, 3, 1));
    expect(lines.where((l) => l.pageBreak).length, 1);
  });

  test('the PDF is well formed and breaks onto new pages', () {
    final lines = [
      for (var i = 0; i < 120; i++) SlipLine('Line $i'),
    ];
    final text = latin1.decode(slipPdf(lines));
    expect(text.startsWith('%PDF-1.4'), isTrue);
    expect(text.trimRight().endsWith('%%EOF'), isTrue);
    expect(RegExp(r'/Type /Page ').allMatches(text).length, greaterThan(1));
  });
}
