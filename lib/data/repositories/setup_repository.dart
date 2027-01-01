import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../core/errors/app_failure.dart';
import '../services/auth_links.dart';
import '../services/connectivity_guard.dart';

part 'setup_repository_is_setup_complete.dart';
part 'setup_repository_register_google.dart';
part 'setup_repository_register_email.dart';

/// First-run setup. `system/setup` is created once, in the same batch as the
/// Leading Director's record.
class SetupRepository {
  static const _secondaryAppName = 'director-setup';

  final FirebaseFirestore _firestore;

  SetupRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// A name the rules accept (2 to 100 characters); editable afterwards.
  static String directorName(String? displayName, String email) {
    var name = (displayName ?? '').trim();
    if (name.length < 2) name = email.split('@').first;
    if (name.length < 2) name = 'Director';
    return name.length > 100 ? name.substring(0, 100) : name;
  }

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
