import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../models/reentry.dart';
import '../models/pending_action.dart';
import '../models/student_status.dart';
import '../repositories/discipline_report_repository.dart';
import '../repositories/staff_repository.dart';
import '../repositories/student_bio_repository.dart';
import '../repositories/student_reentry_repository.dart';
import '../repositories/student_repository.dart';

/// Carries out an assistant's approved student requests (status, bio data,
/// verifying a discipline report), as the Registrar.
class StudentRequestExecutor {
  Future<void> apply(PendingType type, Map<String, dynamic> p) async {
    String text(String key) => p[key] as String;

    switch (type) {
      case PendingType.studentStatus:
        // The student as they are now, so a record closed since is refused.
        final student = await StudentRepository().getById(text('studentId'));
        if (student == null) {
          throw const UnknownFailure('This student record no longer exists.');
        }
        final status = StudentStatus.values.byName(text('status'));
        final transferLetter = p['transferLetter'] as String?;
        final leaving = MovementEntry.leaving(
          status: status,
          personId: student.personKey,
          studentName: student.name,
          fromNumber: student.admissionNumber,
          terminationReason: p['terminationReason'] as String?,
        );
        if (leaving != null) {
          // A transfer out or a termination is written with its history line.
          await StudentReentryRepository().leave(
            student: student,
            status: status,
            transferLetter: transferLetter,
            terminationReason: p['terminationReason'] as String?,
          );
        } else {
          await StudentRepository().updateStudentStatus(
            studentId: student.id,
            status: status,
            transferLetter: transferLetter,
            leaveReason: p['leaveReason'] as String?,
            leaveSemesters: (p['leaveSemesters'] as num?)?.toInt(),
          );
        }
      case PendingType.studentBio:
        await StudentBioRepository().save(
          text('key'),
          Map<String, String>.from(p['values'] as Map),
          photo: p['photo'] is String ? base64Decode(p['photo'] as String) : null,
          removePhoto: p['removePhoto'] == true,
        );
      case PendingType.disciplineVerify:
        final uid = FirebaseAuth.instance.currentUser?.uid;
        final me = uid == null ? null : await StaffRepository().getStaffById(uid);
        if (me == null) {
          throw const UnauthorizedActionFailure('Please sign in again.');
        }
        await DisciplineReportRepository().verifyById(
          text('reportId'),
          outcome: text('outcome'),
          registrarName: me.name,
        );
      case PendingType.disciplineIgnore:
        final uid = FirebaseAuth.instance.currentUser?.uid;
        final me = uid == null ? null : await StaffRepository().getStaffById(uid);
        if (me == null) {
          throw const UnauthorizedActionFailure('Please sign in again.');
        }
        await DisciplineReportRepository().ignoreById(
          text('reportId'),
          outcome: text('outcome'),
          registrarName: me.name,
        );
      default:
        throw const UnknownFailure('This request cannot be approved here.');
    }
  }
}
