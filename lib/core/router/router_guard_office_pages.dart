part of 'router_guard.dart';

String? _registrarOnlyRedirect(
  String path,
  UserRole role,
  bool registrarAssistant,
) {
  // Reviewing a departed tutor's work and handing the files on are the
  // Registrar's and his assistants' (not the Principal level's).
  if (path == AppRoutes.registrarDepartedTutors &&
      role != UserRole.registrar &&
      !registrarAssistant) {
    return staffHomeFor(role);
  }

  // Trash and the semester date are the Registrar's alone.
  if (path == AppRoutes.registrarTrash && role != UserRole.registrar) {
    return staffHomeFor(role);
  }

  // The semester calendar and publishing results: the Registrar and his
  // assistants.
  if ((path == AppRoutes.registrarSemesterCalendar ||
          path == AppRoutes.registrarCircularDates ||
          path == AppRoutes.registrarResults ||
          path == AppRoutes.registrarPublishResults) &&
      role != UserRole.registrar &&
      !registrarAssistant) {
    return staffHomeFor(role);
  }

  // Re-entry is the Registrar's and his assistants' (the rules say so too).
  if ((path == AppRoutes.registrarReentry ||
          path == AppRoutes.registrarReentryStudent) &&
      role != UserRole.registrar &&
      !registrarAssistant) {
    return staffHomeFor(role);
  }

  // Intakes (admission, sets) and applications: the Registrar and his
  // assistants.
  if ((path == AppRoutes.registrarIntakes ||
          path == AppRoutes.registrarAdmissions) &&
      role != UserRole.registrar &&
      !registrarAssistant) {
    return staffHomeFor(role);
  }

  // The Registrar and his assistants decide discipline reports.
  if (path == AppRoutes.disciplineInbox &&
      role != UserRole.registrar &&
      !registrarAssistant) {
    return staffHomeFor(role);
  }

  // The timetable editor: the Registrar and his assistants. Others view.
  final editorPrefix = '${AppRoutes.registrarTimetables}/';
  if (path.startsWith(editorPrefix) &&
      role != UserRole.registrar &&
      !registrarAssistant) {
    return AppRoutes.timetableView(path.substring(editorPrefix.length));
  }
  return null;
}
