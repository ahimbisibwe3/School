/// App roles. Code should always know which role it serves.
enum UserRole {
  /// The school's owner(s). Many are allowed, one is the Leading Director.
  /// No day-to-day work; reads the reports released to them.
  director,

  /// The one Principal; registers first.
  principal,

  /// The one Deputy; only the Principal manages them.
  deputyPrincipal,

  /// Registrar: structure, tutor assignment, students.
  registrar,

  /// Bursar: fees.
  bursar,

  /// Custom position; no management powers by itself.
  staffMember,

  /// Self-registers; the Registrar assigns subjects.
  tutor,

  /// No password; enters by admission number.
  student,
}

extension UserRoleInfo on UserRole {
  /// Human-readable label for UI display.
  String get label {
    switch (this) {
      case UserRole.director:
        return 'Director';
      case UserRole.principal:
        return 'Principal';
      case UserRole.deputyPrincipal:
        return 'Deputy Principal';
      case UserRole.registrar:
        return 'Registrar';
      case UserRole.bursar:
        return 'Bursar';
      case UserRole.staffMember:
        return 'Staff';
      case UserRole.tutor:
        return 'Tutor';
      case UserRole.student:
        return 'Student';
    }
  }

  /// Roles stored in `staff`.
  bool get isStaff =>
      this == UserRole.director ||
      this == UserRole.principal ||
      this == UserRole.deputyPrincipal ||
      this == UserRole.registrar ||
      this == UserRole.bursar ||
      this == UserRole.staffMember;

  /// Principal or Deputy.
  bool get isPrincipalLevel =>
      this == UserRole.principal || this == UserRole.deputyPrincipal;

  /// Public Space moderators; mirrors the rules.
  bool get canModeratePublic => isPrincipalLevel;

  /// May read all posts, versions and removals.
  bool get canReadPublicLog => isPrincipalLevel || this == UserRole.registrar;

  /// The role's Firestore collection.
  String get collectionName {
    switch (this) {
      case UserRole.director:
      case UserRole.principal:
      case UserRole.deputyPrincipal:
      case UserRole.registrar:
      case UserRole.bursar:
      case UserRole.staffMember:
        return 'staff';
      case UserRole.tutor:
        return 'tutors';
      case UserRole.student:
        return 'students';
    }
  }
}
