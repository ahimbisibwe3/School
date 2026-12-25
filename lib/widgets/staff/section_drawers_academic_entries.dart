part of 'section_drawers.dart';

List<DrawerEntry> _academicEntries(
  StaffAccess access,
  _EntryBuilder entry,
  _Act act,
) {
  // Everything about academics.
  return <DrawerEntry>[
    if (access.isRegistrarDuty)
      entry(AppIcons.checkBoxWithCheck, 'Results', 'results',
          AppRoutes.registrarResults),
    if (access.canSeeAcademic)
      entry(Icons.account_tree, 'Structure', 'structure',
          AppRoutes.registrarStructure),
    if (access.canSeeAcademic)
      entry(AppIcons.alarmClock, 'Timetables', 'timetables',
          AppRoutes.registrarTimetables),
    if (access.canRecordAttendance)
      entry(AppIcons.checkMarkButton, 'Attendance', 'attendance',
          AppRoutes.registrarAttendance),
    if (access.isRegistrarDuty)
      entry(AppIcons.spiralCalendar, 'Semester calendar', 'semester-calendar',
          AppRoutes.registrarSemesterCalendar),
    if (access.isRegistrarDuty)
      entry(AppIcons.memo, 'Circular dates', 'circular-dates',
          AppRoutes.registrarCircularDates),
    if (access.canPrepareDocuments || access.isPrincipalLevel)
      entry(Icons.draw, 'Signed documents', 'signed-documents',
          AppRoutes.signedDocuments),
    if (access.canSeeTeachingProgress)
      entry(AppIcons.barChart, 'Teaching progress', 'progress',
          AppRoutes.teachingProgress),
  ];
}
