import '../../core/constants/academic_structure.dart';
import '../../core/utils/admission_number.dart';
import 'student_contact.dart';
import 'student_fee.dart';
import 'student_record.dart';
import 'student_status.dart';

part 'student_entry_program_series.dart';
part 'student_entry_program_type.dart';
part 'student_entry_fee_summary.dart';
part 'student_entry_build.dart';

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

  StudentFee? get _latestFee {
    if (fees.isEmpty) return null;
    return fees.reduce((a, b) => _order(a) >= _order(b) ? a : b);
  }

  static int _order(StudentFee f) => f.year * 10 + f.semester;

  /// Joins the collections. A fee record joins its student by admission number;
  /// a fee record with no student record stays as its own entry, so nothing
  /// disappears. [contacts] is keyed by
  /// [sharedKey] or, before an admission number exists, the payment code.
  static List<StudentEntry> build({
    required List<StudentRecord> students,
    required List<StudentFee> fees,
    required Map<String, StudentContact> contacts,
    Map<String, FeeSummary> feeStatuses = const {},
  }) =>
      _buildEntries(students, fees, contacts, feeStatuses);
}
