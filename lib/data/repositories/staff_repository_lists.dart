part of 'staff_repository.dart';

extension StaffRepositoryLists on StaffRepository {
  /// All staff, newest first (Principal level).
  Stream<List<StaffAccount>> watchAllStaff() {
    return _staff.orderBy('createdAt', descending: true).snapshots().map(
          (snap) => snap.docs.map(StaffAccount.fromFirestore).toList(),
        );
  }

  /// The active Principal and Deputy: who the Registrar may ask to sign.
  Future<List<StaffAccount>> signers() async {
    try {
      final snap = await _staff
          .where('role', whereIn: [
            UserRole.principal.name,
            UserRole.deputyPrincipal.name,
          ])
          .where('status', isEqualTo: 'active')
          .get();
      return snap.docs.map(StaffAccount.fromFirestore).toList();
    } on FirebaseException {
      throw const UnknownFailure('Could not load who can sign. Try again.');
    }
  }

  /// A Registrar's or Bursar's own assistants: staff holding [role]. The
  /// query itself is what the rules check, so it must stay `array-contains`.
  Stream<List<StaffAccount>> watchAssistants(StaffRole role) {
    return _staff
        .where('roles', arrayContains: role.id)
        .snapshots()
        .map((snap) => snap.docs.map(StaffAccount.fromFirestore).toList());
  }

  /// Directors and the Principal: all a Director may list.
  Stream<List<StaffAccount>> watchDirectorsAndPrincipal() {
    return _staff
        .where('role', whereIn: [
          UserRole.director.name,
          UserRole.principal.name,
          UserRole.deputyPrincipal.name,
        ])
        .snapshots()
        .map((snap) => snap.docs.map(StaffAccount.fromFirestore).toList());
  }
}
