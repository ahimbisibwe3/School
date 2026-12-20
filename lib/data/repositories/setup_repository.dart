import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../core/errors/app_failure.dart';
import '../services/auth_links.dart';
import '../services/connectivity_guard.dart';

/// First-run setup. `system/setup` is created once, in the same batch as the
/// Leading Director's record.
class SetupRepository {
  static const _secondaryAppName = 'director-setup';

  final FirebaseFirestore _firestore;

  SetupRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// True once set up. A throw means unknown, never "not set up".
  Future<bool> isSetupComplete() async {
    final doc = await _firestore.collection('system').doc('setup').get();
    return doc.exists;
  }

  /// Creates the Leading Director from a Google account. Uses a secondary
  /// Firebase app so the app's own auth state isn't touched until the record
  /// exists; the caller signs in after.
  Future<void> registerDirector(AuthCredential google) async {
    await ConnectivityGuard.requireOnline();
    final app = await _secondaryApp();
    final auth = FirebaseAuth.instanceFor(app: app);
    final firestore = FirebaseFirestore.instanceFor(app: app);

    final User user;
    try {
      user = (await auth.signInWithCredential(google)).user!;
    } on FirebaseAuthException catch (e) {
      throw StaffManagementFailure(
        e.message ?? 'Google sign-in failed. Please try again.',
      );
    }

    final email = (user.email ?? '').trim().toLowerCase();
    try {
      final batch = firestore.batch();
      batch.set(firestore.collection('system').doc('setup'), {
        'directorUid': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(firestore.collection('staff').doc(user.uid), {
        'name': directorName(user.displayName, email),
        'email': email,
        'role': 'director',
        'leading': true,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': user.uid,
      });
      await batch.commit();
    } catch (e) {
      throw _mapWriteError(e);
    } finally {
      // The Google account is the person's own: sign out, never delete.
      await auth.signOut();
    }
  }

  /// Creates the Leading Director with the email and password they chose, then
  /// emails a link to confirm the address. The new login stays signed in on the
  /// secondary app until [isDirectorEmailConfirmed], so the link can be sent
  /// again. If the records cannot be written, the new login is removed.
  Future<void> registerDirectorWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    await ConnectivityGuard.requireOnline();
    final cleanEmail = email.trim().toLowerCase();
    final app = await _secondaryApp();
    final auth = FirebaseAuth.instanceFor(app: app);
    final firestore = FirebaseFirestore.instanceFor(app: app);

    final User user;
    try {
      user = (await auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      ))
          .user!;
    } on FirebaseAuthException catch (e) {
      throw StaffManagementFailure(switch (e.code) {
        'email-already-in-use' => 'An account with that email already exists.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' => 'That password is too weak. Use a longer one.',
        _ => e.message ?? 'Could not create the account.',
      });
    }

    try {
      final batch = firestore.batch();
      batch.set(firestore.collection('system').doc('setup'), {
        'directorUid': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(firestore.collection('staff').doc(user.uid), {
        'name': directorName(name, cleanEmail),
        'email': cleanEmail,
        'role': 'director',
        'leading': true,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': user.uid,
      });
      await batch.commit();
    } catch (e) {
      // Setup was not saved, so this login must not be left behind.
      try {
        await user.delete();
      } catch (_) {}
      await auth.signOut();
      throw _mapWriteError(e);
    }

    try {
      await user.sendEmailVerification(verifyActionSettings());
    } catch (_) {
      // The next screen has a Resend button.
    }
  }

  /// Sends the confirmation link again.
  Future<void> resendDirectorVerification() async {
    final auth = FirebaseAuth.instanceFor(app: await _secondaryApp());
    final user = auth.currentUser;
    if (user == null) {
      throw const StaffManagementFailure(
        'Please sign in with your email and password to continue.',
      );
    }
    try {
      await user.sendEmailVerification(verifyActionSettings());
    } on FirebaseAuthException catch (e) {
      throw StaffManagementFailure(
        e.code == 'too-many-requests'
            ? 'Too many emails sent. Wait a few minutes and try again.'
            : (e.message ?? 'Could not send the email.'),
      );
    }
  }

  /// True once the emailed link has been used. Signs the secondary app out
  /// then, so the caller can sign in on the main app.
  Future<bool> isDirectorEmailConfirmed() async {
    final auth = FirebaseAuth.instanceFor(app: await _secondaryApp());
    final user = auth.currentUser;
    if (user == null) return false;
    try {
      await user.reload();
    } on FirebaseAuthException {
      return false;
    }
    if (!(auth.currentUser?.emailVerified ?? false)) return false;
    await auth.signOut();
    return true;
  }

  /// A name the rules accept (2 to 100 characters); editable afterwards.
  static String directorName(String? displayName, String email) {
    var name = (displayName ?? '').trim();
    if (name.length < 2) name = email.split('@').first;
    if (name.length < 2) name = 'Director';
    return name.length > 100 ? name.substring(0, 100) : name;
  }

  AppFailure _mapWriteError(Object e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return const StaffManagementFailure(
        'This school has already been set up. Ask the Leading Director for '
        'an invite.',
      );
    }
    if (e is FirebaseException && e.code == 'unavailable') {
      return const StaffManagementFailure(
        'No internet connection. Check your connection and try again.',
      );
    }
    return StaffManagementFailure('Setup failed: $e');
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
