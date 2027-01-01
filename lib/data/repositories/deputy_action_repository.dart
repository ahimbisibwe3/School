import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../models/deputy_termination.dart';
import '../models/termination.dart';
import '../services/connectivity_guard.dart';
import 'principal_action_repository.dart';

part 'deputy_action_repository_staff.dart';
part 'deputy_action_repository_future.dart';

/// What the Directors do about the Deputy: only all of them together can
/// terminate. The rules re-check every write.
class DeputyActionRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DeputyActionRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
}
