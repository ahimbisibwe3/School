part of 'auth_provider.dart';

extension AuthProviderFirebaseUser on AuthProvider {
  User? get firebaseUser => _firebaseUser;

  /// A student account: signed in, and neither staff, tutor nor applicant.
  bool get isStudentAccount =>
      _studentAccount &&
      _firebaseUser != null &&
      _resolvedRole == null &&
      _application == null;

  /// A parent or guardian signed in with the student's details: a student
  /// account that can only read.
  bool get isGuardian => isStudentAccount && _guardianOfId != null;

  /// The students record id a guardian session is for.
  String? get guardianOfId => _guardianOfId;

  /// The parent's name the Registrar or Bursar saved; empty if none.
  String get guardianName => _guardianName;

  UserRole? get resolvedRole => _resolvedRole;

  StaffAccount? get staffAccount => _staffAccount;

  TutorAccount? get tutorAccount => _tutorAccount;

  StaffApplication? get application => _application;

  /// Signed in with an application that has not been approved yet.
  bool get isApplicant => _application != null && _resolvedRole == null;

  /// Signed in with Google but has no account yet. They continue into Create
  /// account instead of being told "No account found".
  bool get needsRegistration =>
      _awaitingRegistration &&
      _firebaseUser != null &&
      _resolvedRole == null &&
      _application == null;

  /// A tutor who registered and is waiting for the Principal or Deputy. They
  /// share the waiting screen with staff applicants.
  bool get isPendingTutor =>
      _resolvedRole == UserRole.tutor && (_tutorAccount?.isPending ?? false);

  bool get isSignedIn => _firebaseUser != null;

  /// An active staff member with no phone number on file. Every staff member
  /// has one, so this shows the one-time prompt to add it. Tutors give theirs
  /// when they register.
  bool get needsPhone =>
      isUsableStaffSession && !(_staffAccount?.hasPhone ?? true);

  /// Saves the signed-in staff member's own phone number. The live copy of
  /// their record then clears the prompt.
  Future<void> saveOwnPhone(String phone) =>
      _staffRepository.updateOwnPhone(phone);

  /// A custom-position staff member resigns. The live copy of their record
  /// then ends the session.
  Future<void> resignOwnStaff() => _staffRepository.resignSelf();

  /// Registrar or assistant; mirrors isRegistrarDuty().
  bool get hasRegistrarDuty =>
      _resolvedRole == UserRole.registrar ||
      (_staffAccount?.hasRole(StaffRole.registrarAssistant) ?? false);

  /// The built-in Bursar, or a Bursar assistant. Mirrors `isBursarDuty()`.
  bool get hasBursarDuty =>
      _resolvedRole == UserRole.bursar ||
      (_staffAccount?.hasRole(StaffRole.bursarAssistant) ?? false);

  /// Active staff and tutors; mirrors canPost().
  bool get canPostPublicly =>
      (isUsableStaffSession && _resolvedRole != UserRole.director) ||
      isUsableTutorSession;

  bool get isResolving => _isResolving;

  AppFailure? get lastError => _lastError;

  /// Resolved and active staff.
  bool get isUsableStaffSession =>
      _resolvedRole != null &&
      _resolvedRole!.isStaff &&
      _staffAccount != null &&
      _staffAccount!.isActive;

  /// Resolved and active tutor.
  bool get isUsableTutorSession =>
      _resolvedRole == UserRole.tutor &&
      _tutorAccount != null &&
      _tutorAccount!.isActive;
}
