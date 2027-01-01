part of 'setup_repository.dart';

extension SetupRepositoryRegisterGoogle on SetupRepository {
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
        'name': SetupRepository.directorName(user.displayName, email),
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
}
