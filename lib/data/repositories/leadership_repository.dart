import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../models/leader_replacement.dart';
import '../models/termination.dart';
import '../services/connectivity_guard.dart';
import 'principal_action_repository.dart';

part 'leadership_repository_staff.dart';
part 'leadership_repository_propose_replacement.dart';

/// Handover, replacing a lost Leading Director, and removing or reinstating a
/// Director.
/// Each change is one batch; the rules re-check every side of it.
class LeadershipRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  LeadershipRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
}
