part of 'staff_access.dart';

extension StaffAccessCanApproveTutors on StaffAccess {
  /// Approve or reject a new tutor registration (Principal level only).
  bool get canApproveTutors => isPrincipalLevel;

  /// Terminate, reinstate and clear accounts: Principal / Deputy only.
  /// The Registrar and the Bursar suspend or reactivate their own assistants.
  bool get canSuspendAssistants => isRegistrar || isBursar;

  /// The Archive of terminated people (hold files, clear). Terminating and
  /// reinstating are the Leading Director's alone, so not here.
  bool get canOpenArchive => isPrincipalLevel;

  /// A new access code for a tutor who lost their phone or code.
  bool get canIssueTutorCodes => isPrincipalLevel;

  /// Assign tutors to subjects: the Registrar's and his assistants' (an
  /// assistant's waits for approval while the Registrar's Auto-verify is off).
  /// Removing an assignment moves it to the Trash and waits for the
  /// Registrar while his Auto-verify is off.
  bool get canAssignTutors => isRegistrarDuty;

  /// Held files of departed tutors, for hand-over; and signing off the audit
  /// of a departed tutor's work.
  bool get canHandOverWork => isRegistrarDuty;

  bool get canReviewDepartedTutors => isRegistrarDuty;

  /// Set a student's status and edit their bio data: the Registrar's and his
  /// assistants' (an assistant's waits for approval while the Registrar's
  /// Auto-verify is off).
  bool get canSetStudentStatus => isRegistrarDuty;

  bool get canEditStudentBio => isRegistrarDuty;

  /// The Discipline inbox: assistants may verify or ignore a report. Ignoring
  /// moves it to the Trash and waits for the Registrar while his Auto-verify
  /// is off. Reading and restoring the Trash stay his.
  bool get canDecideDiscipline => isRegistrarDuty;

  bool get canIgnoreDisciplineReports => isRegistrarDuty;

  /// Bio: Registrar and Bursar sides read; Principal views.
  bool get canSeeStudentBio => isPrincipalLevel || isRegistrarDuty || isBursarDuty;

  /// Recording and changing cases; others send reports.
  bool get canEditCases => isRegistrarDuty;

  /// Placements are the Registrar's work; the Principal only views them.
  bool get canEditPlacements => isRegistrarDuty;

  /// Teaching progress: Principal level, the Registrar and his assistants.
  /// Tutors see their own; the Bursar side and other staff do not.
  bool get canSeeTeachingProgress => isPrincipalLevel || isRegistrarDuty;

  /// The home screen for this role.
  String get homeRoute {
    switch (role) {
      case UserRole.director:
        return AppRoutes.directorHome;
      case UserRole.principal:
      case UserRole.deputyPrincipal:
        return AppRoutes.principalDashboard;
      case UserRole.registrar:
        return AppRoutes.registrarDashboard;
      case UserRole.bursar:
        return AppRoutes.bursarDashboard;
      case UserRole.staffMember:
        return AppRoutes.staffHome;
      case UserRole.tutor:
      case UserRole.student:
      case null:
        return AppRoutes.roleSelect;
    }
  }
}

extension StaffAccessSuggestionBox on StaffAccess {
  /// Receives the suggestion box: the Registrar and assistants, the Principal
  /// and the Deputy. (Tutors are checked separately; Directors never.)
  bool get canUseSuggestionBox =>
      role != UserRole.director && (isRegistrarDuty || isPrincipalLevel);
}
