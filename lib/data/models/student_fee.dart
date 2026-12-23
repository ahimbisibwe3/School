import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/academic_structure.dart';

part 'student_fee_payment.dart';
part 'student_fee_tuition_change.dart';

enum FeeStatus {
  notPaid('Not paid'),
  partlyPaid('Balance due'),
  cleared('Cleared');

  final String label;
  const FeeStatus(this.label);
}

/// One student's tuition per semester, never on `students`. Whole UGX; balance
/// is derived.
class StudentFee {
  final String id;
  final String paymentNumber;
  /// Empty until the student has been given one.
  final String admissionNumber;
  final String name;
  final ProgramType programType;
  final int year;
  final int semester;
  final int tuition;

  /// An opening balance from before the app, entered once when the first
  /// record is opened. Part of what the student owes this semester.
  final int broughtForward;
  final int paid;

  const StudentFee({
    required this.id,
    required this.paymentNumber,
    required this.admissionNumber,
    required this.name,
    required this.programType,
    required this.year,
    required this.semester,
    required this.tuition,
    this.broughtForward = 0,
    required this.paid,
  });

  /// One record per student per semester. The rules check this same shape.
  static String idFor(String paymentNumber, int year, int semester) =>
      '${paymentNumber}_Y${year}S$semester';

  /// Upper case, no spaces.
  static String normalizeNumber(String input) =>
      input.replaceAll(RegExp(r'\s'), '').toUpperCase();

  /// Null if valid: 4-10 letters/digits.
  static String? numberError(String input) =>
      RegExp(r'^[A-Z0-9]{4,10}$').hasMatch(normalizeNumber(input))
          ? null
          : 'Enter the payment code (4 to 10 letters or digits)';

  /// Negative when the student has paid more than the tuition.
  int get balance => demand - paid;

  /// Tuition plus any opening balance: what the student has to pay.
  int get demand => tuition + broughtForward;

  FeeStatus get status {
    if (balance <= 0) return FeeStatus.cleared;
    return paid > 0 ? FeeStatus.partlyPaid : FeeStatus.notPaid;
  }

  factory StudentFee.fromMap(String id, Map<String, dynamic> data) {
    return StudentFee(
      id: id,
      paymentNumber: data['paymentNumber'] as String,
      admissionNumber: data['admissionNumber'] as String,
      name: data['name'] as String,
      programType: ProgramType.values.byName(data['programType'] as String),
      year: data['year'] as int,
      semester: data['semester'] as int,
      tuition: data['tuition'] as int,
      broughtForward: (data['broughtForward'] as num?)?.toInt() ?? 0,
      paid: data['paid'] as int,
    );
  }

  factory StudentFee.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) =>
      StudentFee.fromMap(doc.id, doc.data()!);
}

enum PaymentMethod {
  bank('Bank'),
  schoolPay('School Pay'),
  correction('Correction'),
  // Kept only so old records still parse. Not offered for new payments.
  mobileMoney('Mobile money'),
  cash('Cash');

  final String label;
  const PaymentMethod(this.label);

  /// What the Bursar can pick for a new payment: bank, the student's School
  /// Pay code, or a correction. Mobile money and cash are no longer taken.
  static const List<PaymentMethod> selectable = [bank, schoolPay, correction];
}
