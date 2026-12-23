import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/admission_number.dart';
import '../models/student_record.dart';
import '../models/student_status.dart';
import '../models/uhpab.dart';
import '../models/uhpab_attempt.dart';
import '../repositories/fee_repository.dart';

/// What still stands between a student and graduating; empty when none does.
/// Graduating needs a completed course, a nil tuition balance, every UHPAB
/// paper passed and the HTIN UHPAB gave when it verified the student.
Future<List<String>> graduationBlockers(
  StudentRecord student, {
  FirebaseFirestore? firestore,
  FeeRepository? fees,
}) async {
  final db = firestore ?? FirebaseFirestore.instance;
  final blockers = <String>[];
  if (student.status != StudentStatus.completedCourse) {
    blockers.add('The course is not completed yet.');
  }
  if ((student.htin ?? '').trim().isEmpty) {
    blockers.add('No HTIN recorded: UHPAB has not verified this student.');
  }
  final owed = <String>[];
  for (final fee in await (fees ?? FeeRepository()).recordsForStudent(
    student.admissionNumber,
  )) {
    if (fee.balance > 0) owed.add('Year ${fee.year}, Semester ${fee.semester}');
  }
  if (owed.isNotEmpty) {
    blockers.add('Tuition balance is not zero: ${owed.join('; ')}.');
  }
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
