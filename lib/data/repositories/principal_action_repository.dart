import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../core/errors/app_failure.dart';
import '../models/principal_termination.dart';
import '../models/termination.dart';
import '../services/connectivity_guard.dart';
import '../services/auth_links.dart';

part 'principal_action_repository_staff.dart';
part 'principal_action_repository_approve.dart';
part 'principal_action_repository_future.dart';

/// What Directors do about the Principal. Rules re-check every write.
class PrincipalActionRepository {
  static const _secondaryAppName = 'principal-replacement';

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  PrincipalActionRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  Future<FirebaseApp> _secondaryApp() async {
    for (final app in Firebase.apps) {
      if (app.name == _secondaryAppName) return app;
    }
    return Firebase.initializeApp(
      name: _secondaryAppName,
      options: Firebase.app().options,
    );
  }
}
