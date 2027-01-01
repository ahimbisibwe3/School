import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../models/intake.dart';
import '../models/pending_action.dart';
import '../services/connectivity_guard.dart';
import '../services/verification_gate.dart';

part 'intake_repository_intakes.dart';

/// `intakes/{label}`: admission intakes. The Registrar creates them, closes
/// and reopens admission, marks them UHPAB-verified (which closes them for
/// good) and types each series' set. The Registrar and assistants read. An
/// assistant's change waits for the Registrar while Auto-verify is off
/// ([VerificationGate]).
class IntakeRepository {
  static const _gate = VerificationGate();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  IntakeRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Opens a new intake, with admission open. [label] must be as returned by
  /// [Intake.normalizeLabel]; a label already in use is refused.
  Future<void> create(String label) async {
    final uid = _uid();
    final doc = _intakes.doc(label);
    await _write(() async {
      if ((await doc.get()).exists) {
        throw UnknownFailure('The intake $label already exists.');
      }
      await _gate.hold(
        PendingType.intakeCreate,
        target: 'intakes',
        summary: 'Open the intake $label',
        payload: () => {'label': label},
      );
      await doc.set({
        'label': label,
        'admissionOpen': true,
        'uhpabVerified': false,
        'sets': <String, dynamic>{},
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Closes or reopens admission. A verified intake cannot be reopened.
  Future<void> setAdmissionOpen(Intake intake, bool open) async {
    if (open && !intake.canReopen) {
      throw const UnknownFailure(
        'UHPAB has verified this intake, so it stays closed.',
      );
    }
    await _gate.hold(
      PendingType.intakeAdmission,
      target: 'intakes',
      summary: '${open ? 'Reopen' : 'Close'} admission to ${intake.label}',
      payload: () => {'intakeId': intake.id, 'open': open},
    );
    await _edit(intake.id, {'admissionOpen': open});
  }

  /// UHPAB has finished verifying the intake: closes it for good.
  Future<void> markVerified(Intake intake) async {
    await _gate.hold(
      PendingType.intakeVerify,
      target: 'intakes',
      summary: 'Mark ${intake.label} as UHPAB verified (closes it for good)',
      payload: () => {'intakeId': intake.id},
    );
    await _edit(intake.id, {'uhpabVerified': true, 'admissionOpen': false});
  }

  /// Types the set for each series; a series left out keeps no set.
  Future<void> setSets(Intake intake, Map<SetSeries, num> sets) async {
    final typed = {for (final e in sets.entries) e.key.name: e.value};
    await _gate.hold(
      PendingType.intakeSets,
      target: 'intakes',
      summary: 'Sets for ${intake.label}: '
          '${typed.isEmpty ? 'none' : typed.entries.map((e) => '${e.key} ${e.value}').join(', ')}',
      payload: () => {'intakeId': intake.id, 'sets': typed},
    );
    await _edit(intake.id, {'sets': typed});
  }
}
