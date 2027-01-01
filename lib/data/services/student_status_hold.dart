import '../models/pending_action.dart';
import '../models/student_status.dart';
import 'verification_gate.dart';

/// Called before a student's status is written: an assistant's change waits
/// for the Registrar's approval while his Auto-verify is off (it throws
/// [SentForApproval]); otherwise it returns and the write goes ahead.
Future<void> holdStatusChange({
  required String studentId,
  required StudentStatus status,
  String? transferLetter,
  String? leaveReason,
  int? leaveSemesters,
  String? terminationReason,
}) =>
    const VerificationGate().holdLazy(
      PendingType.studentStatus,
      target: 'students/$studentId',
      summary: () async {
        final name = await recordLabel(
          'students/$studentId',
          fallback: 'a student',
        );
        return 'Set $name to ${status.label}';
      },
      payload: () => {
        'studentId': studentId,
        'status': status.name,
        if (transferLetter != null) 'transferLetter': transferLetter,
        if (leaveReason != null) 'leaveReason': leaveReason,
        if (leaveSemesters != null) 'leaveSemesters': leaveSemesters,
        if (terminationReason != null) 'terminationReason': terminationReason,
      },
    );
