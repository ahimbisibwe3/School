import 'package:intl/intl.dart';
import '../../data/models/fee_view.dart';
import '../../data/models/school_bio.dart';
import '../../data/models/student_fee.dart';
import '../constants/academic_structure.dart';
import '../constants/user_role.dart';
import '../constants/staff_roles.dart';
import 'fee_slip_pdf.dart';
import 'initials.dart';
import 'money.dart';

part 'fee_slips_parts.dart';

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
  final staffRole = StaffRole.fromId(raw);
  if (staffRole != null) return staffRole.label;
  // Any other stored id, split into words.
  final words = raw.replaceAllMapped(RegExp(r'(?<=[a-z])(?=[A-Z])'), (_) => ' ');
  return words.isEmpty
      ? words
      : words[0].toUpperCase() + words.substring(1).toLowerCase();
}

String _who(SlipPerson p) {
  final position = _position(p.position);
  return '${initialsOf(p.name)}  ${p.name}${position.isEmpty ? '' : ', $position'}';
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

/// The statement, then a receipt for every payment that is not a correction.
List<SlipLine> everything(FeeView view, SchoolBio? bio, DateTime issued) => [
      ...statementLines(view, bio, issued),
      for (final p in inOrder(view.payments))
        if (p.method != PaymentMethod.correction) ...[
          const SlipLine.newPage(),
          ...receiptLines(view, p, bio, issued),
        ],
    ];
