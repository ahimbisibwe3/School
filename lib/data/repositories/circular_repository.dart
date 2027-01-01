import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/carried_balance.dart';
import '../models/circular.dart';
import '../models/circular_class.dart';
import '../models/circular_dates.dart';
import '../models/circular_issue.dart';
import '../models/circular_publish_check.dart';
import '../models/circular_receipt.dart';
import '../models/circular_reminder.dart';
import '../models/pending_action.dart';
import '../services/connectivity_guard.dart';
import '../services/verification_gate.dart';
import 'fee_repository.dart';

part 'circular_balances.dart';
part 'circular_copy.dart';
part 'circular_issuing.dart';
part 'circular_publish.dart';
part 'circular_receipts.dart';
part 'circular_reminders.dart';
part 'circular_support.dart';
part 'circular_write.dart';
part 'circular_repository_more.dart';
part 'circular_repository_correct.dart';
part 'circular_repository_write_dates.dart';

/// The semester circular: wording and payment details and class blocks (the
/// senior Bursar and assistants), reporting dates (the Registrar and
/// assistants). An assistant's change waits for the senior while Auto-verify
/// is off. Methods a test fake
/// overrides stay in this class; the long ones hand over to the parts.
class CircularRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FeeRepository _fees;
  static const _gate = VerificationGate();

  CircularRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FeeRepository? fees,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _fees = fees ?? FeeRepository();
}
