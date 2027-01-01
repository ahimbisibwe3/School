import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/content_item.dart';
import '../models/departed_work.dart';
import '../models/termination.dart';
import '../models/tutor_account.dart';
import '../services/connectivity_guard.dart';

part 'account_exit_repository_firestore.dart';
part 'account_exit_repository_terminate_tutor.dart';
part 'account_exit_repository_mark_audit_reviewed.dart';
part 'account_exit_repository_hand_over.dart';

/// Terminate, reinstate, clear, and handle files; rules decide who.
class AccountExitRepository {

  /// Under Firestore's limit of 500 writes in a batch.
  static const _batchSize = 400;

  Future<void> _holdFiles(TutorAccount tutor) => _run(() async {
        final found = await _content
            .where('uploadedByTutorId', isEqualTo: tutor.id)
            .get();
        final free = [
          for (final d in found.docs)
            if (d.data()['heldBySchool'] != true) d.reference,
        ];
        for (var i = 0; i < free.length; i += _batchSize) {
          final batch = _firestore.batch();
          for (final file in free.skip(i).take(_batchSize)) {
            batch.update(file, {
              'heldBySchool': true,
              'formerTutorId': tutor.id,
              'formerTutorName': tutor.name,
              'heldAt': FieldValue.serverTimestamp(),
            });
          }
          await batch.commit();
        }
      });
}
