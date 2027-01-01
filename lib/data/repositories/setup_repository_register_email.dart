part of 'setup_repository.dart';

extension SetupRepositoryRegisterEmail on SetupRepository {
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
        'name': SetupRepository.directorName(name, cleanEmail),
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
}
