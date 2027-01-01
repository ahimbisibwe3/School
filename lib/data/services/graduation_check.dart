import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/admission_number.dart';
import '../models/student_entry.dart';
import '../models/student_fee.dart';
import '../models/student_record.dart';
import '../models/student_status.dart';
import '../models/uhpab.dart';
import '../models/uhpab_attempt.dart';

/// The tuition blocker, if any. No summary means nothing shows the student
/// has paid, so that blocks too.
String? feeBlocker(FeeSummary summary) {
  if (summary.statuses.isEmpty) {
    return 'No fee record found: ask the Bursar to check.';
  }
  final owed = [
    for (final e in summary.statuses.entries)
      if (e.value != FeeStatus.cleared.name)
        e.key.replaceFirstMapped(
          RegExp(r'^Y(\d)S(\d)$'),
          (m) => 'Year ${m[1]}, Semester ${m[2]}',
        ),
  ]..sort();
  return owed.isEmpty
      ? null
      : 'Tuition balance is not zero: ${owed.join('; ')}.';
}

/// What still stands between a student and graduating; empty when none does.
/// Graduating needs a completed course, a nil tuition balance, every UHPAB
/// paper passed and the HTIN UHPAB gave when it verified the student.
Future<List<String>> graduationBlockers(
  StudentRecord student, {
  FirebaseFirestore? firestore,
}) async {
  final db = firestore ?? FirebaseFirestore.instance;
  final blockers = <String>[];
  if (student.status != StudentStatus.completedCourse) {
    blockers.add('The course is not completed yet.');
  }
  if ((student.htin ?? '').trim().isEmpty) {
    blockers.add('No HTIN recorded: UHPAB has not verified this student.');
  }
  // The Registrar cannot read fee records, only the amount-free summary.
  final summary = FeeSummary.fromMap((await db
          .collection('fee_status')
          .doc(AdmissionNumber.bioKey(student.admissionNumber))
          .get())
      .data());
  final fee = feeBlocker(summary);
  if (fee != null) blockers.add(fee);
  final sittings = await db
      .collection('uhpab_attempts')
      .doc(student.personKey)
      .collection('sittings')
      .get();
  final results = await db
      .collection('uhpab_results')
      .doc(AdmissionNumber.bioKey(student.admissionNumber))
      .get();
  final ledger = AttemptsLedger.merge(
    stored: [for (final d in sittings.docs) UhpabAttempt.fromMap(d.data())],
    units: UhpabResults.fromRecord(results.data()).units,
  );
  final open = ledger.carried();
  if (open.isNotEmpty) {
    blockers.add(
      'UHPAB papers not passed: ${open.map((a) => a.subjectName).join(', ')}.',
    );
  }
  return blockers;
}
