part of 'staff_repository.dart';

extension StaffCreationSteps on StaffRepository {
  Future<void> _requirePrincipalCreator(bool asLeadingDirector) async {
    if (!asLeadingDirector && _auth.currentUser != null) {
      // The rules allow only the Principal; say so before trying.
      final me = await _staff.doc(_auth.currentUser!.uid).get();
      if (me.data()?['role'] != UserRole.principal.name) {
        throw const StaffManagementFailure(
          'Only the Principal adds the Registrar and Bursar.',
        );
      }
    }
  }

  /// Refuses a second Deputy Principal or Principal.
  Future<void> _requireVacancy(UserRole role) async {
    // One Deputy only; rules can't count.
    if (role == UserRole.deputyPrincipal) {
      try {
        final existing = await _staff
            .where('role', isEqualTo: UserRole.deputyPrincipal.name)
            .where('status', isEqualTo: 'active')
            .limit(1)
            .get();
        if (existing.docs.isNotEmpty) {
          throw const StaffManagementFailure(
            'A Deputy Principal already exists. The Directors must '
            'terminate them first.',
          );
        }
      } catch (e) {
        throw _mapWriteError(e);
      }
    }

    // One Principal only.
    if (role == UserRole.principal) {
      try {
        final existing = await _staff
            .where('role', isEqualTo: UserRole.principal.name)
            .limit(1)
            .get();
        if (existing.docs.isNotEmpty) {
          throw const StaffManagementFailure('There is already a Principal.');
        }
      } catch (e) {
        throw _mapWriteError(e);
      }
    }
  }

  Future<void> _writeStaffRecord({
    required User newUser,
    required String name,
    required String email,
    required String phone,
    required UserRole role,
    required String creatorUid,
  }) async {
    final record = <String, dynamic>{
      'name': name,
      'email': email,
      'phone': phone.trim(),
      'role': role.name,
      if (role == UserRole.director) 'leading': false,
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': creatorUid,
    };
    if (role == UserRole.director) {
      // The record and its roster entry go together.
      await PrincipalActionRepository(
        firestore: _firestore,
        auth: _auth,
      ).syncRoster();
      final batch = _firestore.batch()
        ..set(_staff.doc(newUser.uid), record)
        ..update(_firestore.collection('director_roster').doc('current'), {
          'uids': FieldValue.arrayUnion([newUser.uid]),
        });
      await batch.commit();
    } else {
      await _staff.doc(newUser.uid).set(record);
    }
  }
}
