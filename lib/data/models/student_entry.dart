import '../../core/constants/academic_structure.dart';
import '../../core/utils/admission_number.dart';
import 'student_contact.dart';
import 'student_fee.dart';
import 'student_record.dart';
import 'student_status.dart';

/// The series a set belongs to. A set number repeats across series (set 7
/// Certificate is not set 7 Diploma Extension), and a set holds one class per
/// course (Midwifery and Nursing).
enum ProgramSeries {
  certificate('Certificate'),
  diplomaDirect('Diploma Direct Entry'),
  diplomaExtension('Diploma Extension');

  final String label;
  const ProgramSeries(this.label);

  static ProgramSeries of(ProgramType type) {
    switch (type) {
      case ProgramType.certificateMidwifery:
      case ProgramType.certificateNursing:
        return ProgramSeries.certificate;
      case ProgramType.diplomaDirectMidwifery:
      case ProgramType.diplomaDirectNursing:
        return ProgramSeries.diplomaDirect;
      case ProgramType.diplomaExtensionMidwifery:
      case ProgramType.diplomaExtensionNursing:
        return ProgramSeries.diplomaExtension;
    }
  }
}

/// What `fee_status` holds for one person: tuition status per semester
/// (`Y1S2` -> status name). No amounts, no payment code.
class FeeSummary {
  final Map<String, String> statuses;
  const FeeSummary({this.statuses = const {}});

  factory FeeSummary.fromMap(Map<String, dynamic>? data) => FeeSummary(
        statuses: Map<String, String>.from((data?['statuses'] as Map?) ?? const {}),
      );

  bool sameAs(FeeSummary other) {
    if (statuses.length != other.statuses.length) return false;
    for (final e in statuses.entries) {
      if (other.statuses[e.key] != e.value) return false;
    }
    return true;
  }
}

/// One person as the Registrar, Bursar and Principal see them: the student
/// record joined with the fee records and contact details.
/// Built from the separate collections; nothing here is stored.
///
/// The Registrar cannot read tuition, so for that view [fees] is empty.
class StudentEntry {
  /// Null for a fee record with no matching student record.
  final StudentRecord? student;
  final String name;

  /// Blank until the student has one.
  final String admissionNumber;

  /// Blank when the student has no fee record (or the viewer cannot read it).
  final String paymentNumber;
  final StudentContact contact;

  /// Every semester's fee record, any order.
  final List<StudentFee> fees;

  /// Tuition status per semester (`Y1S2` -> status name) from `fee_status`.
  /// What the Registrar sees instead of [fees]; no amounts.
  final Map<String, String> statusSummary;

  const StudentEntry({
    required this.student,
    required this.name,
    required this.admissionNumber,
    required this.paymentNumber,
    required this.contact,
    required this.fees,
    this.statusSummary = const {},
  });

  ProgramType? get programType =>
      student?.programType ?? (fees.isEmpty ? null : fees.first.programType);

  ProgramSeries? get series {
    final type = programType;
    return type == null ? null : ProgramSeries.of(type);
  }

  /// Null when the student has no set (older students, or no record).
  num? get setNumber => student?.setNumber;

  StudentStatus? get status => student?.status;

  /// The student's own year, from the student record when there is one.
  int? get year => student?.year ?? _latestFee?.year;
  int? get semester => student?.semester ?? _latestFee?.semester;

  StudentFee? get _latestFee {
    if (fees.isEmpty) return null;
    return fees.reduce((a, b) => _order(a) >= _order(b) ? a : b);
  }

  static int _order(StudentFee f) => f.year * 10 + f.semester;

  /// The fee record of [year] and [semester], else null.
  StudentFee? feeFor(int year, int semester) {
    for (final fee in fees) {
      if (fee.year == year && fee.semester == semester) return fee;
    }
    return null;
  }

  /// The fee record shown by default: the student's current semester, else
  /// the newest one on file.
  StudentFee? get currentFee {
    final y = student?.year;
    final s = student?.semester;
    if (y != null && s != null) {
      final exact = feeFor(y, s);
      if (exact != null) return exact;
    }
    return _latestFee;
  }

  /// The tuition status of the current semester: from the fee record when the
  /// viewer can read fees, else from the amount-free summary.
  FeeStatus? get currentFeeStatus {
    final fee = currentFee;
    if (fee != null) return fee.status;
    if (statusSummary.isEmpty) return null;
    final y = student?.year;
    final sem = student?.semester;
    String? name = y != null && sem != null ? statusSummary['Y${y}S$sem'] : null;
    if (name == null) {
      final newest = statusSummary.keys.toList()..sort();
      name = statusSummary[newest.last];
    }
    for (final status in FeeStatus.values) {
      if (status.name == name) return status;
    }
    return null;
  }

  /// The key of this person's shared bio and contact records: the bio key of
  /// the admission number, else the payment code.
  String get sharedKey =>
      admissionNumber.isNotEmpty ? AdmissionNumber.bioKey(admissionNumber) : paymentNumber;

  /// Joins the collections. A fee record joins its student by admission number;
  /// a fee record with no student record stays as its own entry, so nothing
  /// disappears. [contacts] is keyed by
  /// [sharedKey] or, before an admission number exists, the payment code.
  static List<StudentEntry> build({
    required List<StudentRecord> students,
    required List<StudentFee> fees,
    required Map<String, StudentContact> contacts,
    Map<String, FeeSummary> feeStatuses = const {},
  }) {
    final byNumber = <String, List<StudentFee>>{};
    final byPayment = <String, List<StudentFee>>{};
    for (final fee in fees) {
      if (fee.admissionNumber.isNotEmpty) {
        (byNumber[fee.admissionNumber] ??= []).add(fee);
      } else {
        (byPayment[fee.paymentNumber] ??= []).add(fee);
      }
    }

    final entries = <StudentEntry>[];
    final used = <String>{};
    StudentContact contactFor(String number, String payment) =>
        contacts[number.isEmpty ? payment : AdmissionNumber.bioKey(number)] ??
        contacts[payment] ??
        StudentContact.empty;

    for (final student in students) {
      final own = byNumber[student.admissionNumber] ?? const <StudentFee>[];
      used.add(student.admissionNumber);
      final payment = own.isEmpty ? '' : own.first.paymentNumber;
      final summary = feeStatuses[AdmissionNumber.bioKey(student.admissionNumber)];
      entries.add(StudentEntry(
        student: student,
        name: student.name,
        admissionNumber: student.admissionNumber,
        paymentNumber: payment,
        contact: contactFor(student.admissionNumber, payment),
        fees: own,
        statusSummary: summary?.statuses ?? const {},
      ));
    }
    // Fee records whose admission number matches no student record.
    byNumber.forEach((number, own) {
      if (used.contains(number)) return;
      entries.add(StudentEntry(
        student: null,
        name: own.first.name,
        admissionNumber: number,
        paymentNumber: own.first.paymentNumber,
        contact: contactFor(number, own.first.paymentNumber),
        fees: own,
      ));
    });
    // Fee records with no admission number yet.
    byPayment.forEach((payment, own) {
      entries.add(StudentEntry(
        student: null,
        name: own.first.name,
        admissionNumber: '',
        paymentNumber: payment,
        contact: contactFor('', payment),
        fees: own,
      ));
    });
    return entries;
  }
}
