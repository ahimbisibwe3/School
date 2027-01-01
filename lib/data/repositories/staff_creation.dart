part of 'staff_repository.dart';

extension StaffCreation on StaffRepository {
  /// Creates staff with a random password and emails a reset link. The
  /// Leading Director invites the Directors, the Principal and the Deputy;
  /// the Principal adds only the Registrar and Bursar. Everyone else applies
  /// for themselves and is approved (StaffApplicationRepository). Returns the
  /// new person's uid.
  Future<String> createStaff({
    required String name,
    required String email,
    required String phone,
    required UserRole role,
    bool asLeadingDirector = false,
  }) async {
    await ConnectivityGuard.requireOnline();
    final phoneError = validatePhone(phone);
    if (phoneError != null) throw StaffManagementFailure(phoneError);
    // The Leading Director invites Directors, the Principal and the Deputy;
    // the Principal adds the Registrar and Bursar.
    final creatable = asLeadingDirector
        ? const [
            UserRole.director,
            UserRole.principal,
            UserRole.deputyPrincipal,
          ]
        : const [UserRole.registrar, UserRole.bursar];
    if (!creatable.contains(role)) {
      throw const StaffManagementFailure(
        'That position cannot be added here. Other staff register '
        'themselves; approve them under Applications.',
      );
    }
    await _requirePrincipalCreator(asLeadingDirector);
    final creatorUid = _auth.currentUser?.uid;
    if (creatorUid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }

    await _requireVacancy(role);

    final secondary = FirebaseAuth.instanceFor(app: await _secondaryApp());
    try {
      final UserCredential credential;
      try {
        credential = await secondary.createUserWithEmailAndPassword(
          email: email,
          password: _randomPassword(),
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          throw const StaffManagementFailure(
            'An account with that email already exists.',
          );
        }
        if (e.code == 'invalid-email') {
          throw const StaffManagementFailure('Enter a valid email address.');
        }
        throw StaffManagementFailure(
          e.message ?? 'Could not create the account.',
        );
      }

      final newUser = credential.user!;
      try {
        await _writeStaffRecord(
          newUser: newUser,
          name: name,
          email: email,
          phone: phone,
          role: role,
          creatorUid: creatorUid,
        );
      } catch (e) {
        // Do not leave a login with no staff record behind.
        await newUser.delete().catchError((_) {});
        throw _mapWriteError(e);
      }

      try {
        await secondary.sendPasswordResetEmail(
          email: email,
          actionCodeSettings: authActionSettings(invite: true),
        );
      } on FirebaseAuthException catch (e) {
        throw StaffManagementFailure(
          'The account was created, but the invite email failed '
          '(${e.message ?? e.code}). Use "Resend invite" on the staff list.',
        );
      }
      return newUser.uid;
    } finally {
      await secondary.signOut();
    }
  }
}
