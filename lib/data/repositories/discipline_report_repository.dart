import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/admission_number.dart';
import '../models/discipline_report.dart';
import '../models/notice.dart';
import '../models/pending_action.dart';
import '../models/trash_item.dart';
import 'notice_repository.dart';
import 'trash_repository.dart';
import '../services/connectivity_guard.dart';
import '../services/verification_gate.dart';

part 'discipline_report_repository_firestore.dart';
part 'discipline_report_repository_decide_by_id.dart';
part 'discipline_report_repository_stage_ignore.dart';

/// `discipline_reports`: logging by staff and tutors, and the Registrar's
/// decision. The rules decide who may do what.
class DisciplineReportRepository {
  static const _gate = VerificationGate();

  /// Verifies or ignores [report] and tells the reporter, in one batch.
  /// Verifying also creates the case and shows it to the student. Ignoring
  /// moves the report to Trash (the Registrar can restore it).
  Future<void> decide(
    DisciplineReport report, {
    required bool verify,
    required String outcome,
    required String registrarName,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _uid;
    // An assistant's decision waits for approval while the Registrar's
    // Auto-verify is off.
    await _gate.hold(
      verify ? PendingType.disciplineVerify : PendingType.disciplineIgnore,
      target: 'discipline_reports/${report.id}',
      summary: '${verify ? 'Verify' : 'Ignore'} report on '
          '${report.studentName} (${report.admissionNumber})',
      payload: () => {'reportId': report.id, 'outcome': outcome},
    );
    final batch = _firestore.batch();
    if (verify) {
      _stageVerify(batch, report, uid, outcome);
    } else {
      await _stageIgnore(batch, report, uid, outcome);
    }
    batch.set(
      _firestore.collection('notices').doc(),
      NoticeRepository.build(
        toUid: report.reportedBy,
        kind: NoticeKind.disciplineOutcome,
        title: verify ? 'Your report was verified' : 'Your report was reviewed',
        body: outcome,
        fromUid: uid,
        fromName: registrarName,
        ref: (type: 'discipline_report', id: report.id),
      ),
    );
    await _commit(batch.commit);
  }
}
