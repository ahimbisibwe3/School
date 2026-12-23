import 'package:intl/intl.dart';
import '../../data/models/fee_view.dart';
import '../../data/models/school_bio.dart';
import '../../data/models/student_fee.dart';
import '../constants/academic_structure.dart';
import '../constants/user_role.dart';
import 'fee_slip_pdf.dart';
import 'initials.dart';
import 'money.dart';

final _when = DateFormat('d MMM yyyy, HH:mm');
final _day = DateFormat('d MMM yyyy');

DateTime _at(FeePayment p) => p.when ?? DateTime.fromMillisecondsSinceEpoch(0);

/// Oldest first, by the date paid.
List<FeePayment> inOrder(List<FeePayment> payments) =>
    [...payments]..sort((a, b) => _at(a).compareTo(_at(b)));

/// What the student still owed right after [payment].
int balanceAfter(StudentFee fee, List<FeePayment> payments, FeePayment payment) {
  var paid = 0;
  for (final p in inOrder(payments)) {
    paid += p.amount;
    if (identical(p, payment)) break;
  }
  return fee.demand - paid;
}

String _position(String raw) {
  for (final role in UserRole.values) {
    if (role.name == raw) return role.label;
  }
  // e.g. bursarAssistant -> Bursar assistant
  final words = raw.replaceAllMapped(RegExp(r'(?<=[a-z])(?=[A-Z])'), (_) => ' ');
  return words.isEmpty
      ? words
      : words[0].toUpperCase() + words.substring(1).toLowerCase();
}

String _who(SlipPerson p) {
  final position = _position(p.position);
  return '${initialsOf(p.name)}  ${p.name}${position.isEmpty ? '' : ', $position'}';
}

List<SlipLine> _header(SchoolBio? bio, String title) {
  final name = (bio?.name ?? '').trim();
  final accreditation = bio?.accreditationLine ?? '';
  final contact = [bio?.address ?? '', bio?.phone ?? '']
      .where((s) => s.trim().isNotEmpty)
      .join('  |  ');
  return [
    SlipLine(name.isEmpty ? 'configsch' : name,
        size: 18, bold: true, gap: 24),
    if (accreditation.isNotEmpty) SlipLine(accreditation, size: 9, gap: 14),
    if (contact.isNotEmpty) SlipLine(contact, size: 9, gap: 14),
    const SlipLine.space(14),
    SlipLine(title, size: 14, bold: true, gap: 26),
  ];
}

List<SlipLine> _student(StudentFee fee) => [
      SlipLine('Name: ${fee.name}'),
      SlipLine('Admission number: '
          '${fee.admissionNumber.isEmpty ? 'Not yet given' : fee.admissionNumber}'),
      SlipLine('Payment code: ${fee.paymentNumber}'),
      SlipLine('Programme: '
          '${kTrackDefinitions[fee.programType]?.label ?? fee.programType.name}'),
      SlipLine('Year ${fee.year}, Semester ${fee.semester}', gap: 26),
    ];

/// The receipt of one payment. A correction has none.
List<SlipLine> receiptLines(
  FeeView view,
  FeePayment payment,
  SchoolBio? bio,
  DateTime issued,
) {
  final fee = view.fee;
  final prepared = payment.preparedBy;
  final recorded = payment.recordedBy;
  return [
    ..._header(bio, 'Payment receipt'),
    ..._student(fee),
    SlipLine('Receipt or slip number: ${payment.reference}'),
    SlipLine('Method: ${payment.method.label}'),
    SlipLine('Amount paid: ${formatUgx(payment.amount)}', bold: true, size: 13, gap: 22),
    if (payment.when != null) SlipLine('Date and time paid: ${_when.format(payment.when!)}'),
    SlipLine('Balance after this payment: '
        '${formatUgx(balanceAfter(fee, view.payments, payment))}', gap: 26),
    if (prepared != null) ...[
      SlipLine('Prepared by: ${_who(prepared)} (typed signature)'),
      if (recorded != null) SlipLine('Verified by: ${_who(recorded)}'),
    ] else if (recorded != null)
      SlipLine('Recorded by: ${_who(recorded)}'),
    SlipLine('Date issued: ${_day.format(issued)}', gap: 26),
    const SlipLine('Valid with the school stamp.', size: 9),
  ];
}

/// Everything paid for one semester, oldest first, with the balance.
List<SlipLine> statementLines(FeeView view, SchoolBio? bio, DateTime issued) {
  final fee = view.fee;
  final payments = inOrder(view.payments);
  return [
    ..._header(bio, 'Fee statement'),
    ..._student(fee),
    SlipLine('Tuition: ${formatUgx(fee.tuition)}'),
    if (fee.broughtForward > 0)
      SlipLine('Brought forward: ${formatUgx(fee.broughtForward)}'),
    SlipLine('Total due: ${formatUgx(fee.demand)}', bold: true, gap: 26),
    const SlipLine('Payments', bold: true, size: 12, gap: 20),
    if (payments.isEmpty) const SlipLine('No payments recorded.'),
    for (final p in payments)
      SlipLine('${p.when == null ? '-' : _when.format(p.when!)}  '
          '${p.method.label}  ${p.reference}  ${formatUgx(p.amount)}'),
    const SlipLine.space(10),
    SlipLine('Total paid: ${formatUgx(fee.paid)}'),
    SlipLine('${fee.balance < 0 ? 'Credit' : 'Balance'}: '
        '${formatUgx(fee.balance.abs())}', bold: true),
    SlipLine('Status: ${fee.status.label}', gap: 26),
    SlipLine('Date issued: ${_day.format(issued)}', gap: 26),
    const SlipLine('Valid with the school stamp.', size: 9),
  ];
}

/// The statement, then a receipt for every payment that is not a correction.
List<SlipLine> everything(FeeView view, SchoolBio? bio, DateTime issued) => [
      ...statementLines(view, bio, issued),
      for (final p in inOrder(view.payments))
        if (p.method != PaymentMethod.correction) ...[
          const SlipLine.newPage(),
          ...receiptLines(view, p, bio, issued),
        ],
    ];
