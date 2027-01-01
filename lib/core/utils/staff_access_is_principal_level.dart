part of 'staff_access.dart';

extension StaffAccessIsPrincipalLevel on StaffAccess {
  bool get isPrincipalLevel => role?.isPrincipalLevel ?? false;

  bool get isRegistrar => role == UserRole.registrar;

  bool get isBursar => role == UserRole.bursar;

  bool get _isCustom => role == UserRole.staffMember;

  /// The Nurse keeps the drug stock.
  bool get isNurse => _isCustom && roles.contains(StaffRole.nurse);

  /// Who may read the drug stock (the rules agree): the Nurse, Principal
  /// level, the Registrar (read only) and the Bursar.
  bool get canSeeDrugStock =>
      isNurse || isPrincipalLevel || isRegistrar || isBursar;

  /// The senior Registrar or a Registrar assistant: the day-to-day work.
  bool get isRegistrarDuty =>
      isRegistrar || (_isCustom && roles.contains(StaffRole.registrarAssistant));

  /// The senior Bursar or a Bursar assistant: the day-to-day work.
  bool get isBursarDuty =>
      isBursar || (_isCustom && roles.contains(StaffRole.bursarAssistant));

  /// Whose approval queue this person decides; null for everyone else.
  Senior? get senior => role == UserRole.principal
      ? Senior.principal
      : isRegistrar
      ? Senior.registrar
      : isBursar
          ? Senior.bursar
          : null;

  /// Seniors who approve, and the assistants and Deputy who propose.
  bool get takesPartInApprovals =>
      isPrincipalLevel || isRegistrarDuty || isBursarDuty;

  /// True for a custom-position member who holds no role yet.
  bool get hasNoRoles => _isCustom && roles.isEmpty;

  /// "Students" opens fees for Bursar side, else the list.
  String get studentsRoute => isBursarDuty && !isRegistrarDuty
      ? AppRoutes.bursarFees
      : AppRoutes.registrarStudents;

  /// Staff accounts are managed by the Principal and Deputy Principal.
  bool get canManageStaff => isPrincipalLevel;

  /// Only the Principal adds the Deputy, Registrar and Bursar.
  bool get canAddStaff => role == UserRole.principal;

  bool get canSeeTutors => isPrincipalLevel || isRegistrarDuty;

  bool get canSeeAcademic => isPrincipalLevel || isRegistrarDuty;

  bool get canSeeStudents => isPrincipalLevel || isRegistrarDuty || isBursarDuty;

  bool get canSeeFees => isPrincipalLevel || isBursar;

  /// Principal level views academics; the Registrar and his assistants edit.
  /// Deleting moves the item to the Trash and waits for the Registrar while
  /// his Auto-verify is off.
  bool get canEditStructure => isRegistrarDuty;

  /// Admission, intakes and re-entry are the Registrar's
  /// and his assistants' (an assistant's waits for approval while the
  /// Registrar's Auto-verify is off).
  bool get canRegisterStudents => isRegistrarDuty;

  bool get canManageIntakes => isRegistrarDuty;

  bool get canReenterStudents => isRegistrarDuty;

  /// Result slips and transcripts: the Registrar and his assistants prepare
  /// them; only the Registrar signs, verifies and releases.
  bool get canPrepareDocuments => isRegistrarDuty;

  /// Coursework and attendance: Registrar only (as in rules).
  bool get canEnterCoursework => isRegistrarDuty;

  bool get canRecordAttendance => isRegistrarDuty;

  /// The Bursar decides which students may see their UHPAB results.
  bool get canManageResultAccess => isBursar;

  /// Ownership; mirrors rules. Tutor suspend: Registrar
  /// or Principal level.
  bool get canSuspendTutors => isPrincipalLevel || isRegistrarDuty;
}
