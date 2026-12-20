part of 'section_drawers.dart';

List<DrawerEntry> _academicEntries(
  StaffAccess access,
  _EntryBuilder entry,
  _Act act,
  VoidCallback? onAddSubject,
) {
  // Everything about academics.
  return <DrawerEntry>[
    if (access.canSeeAcademic)
      entry(Icons.account_tree, 'Structure', 'structure',
          AppRoutes.registrarStructure),
    if (access.canEditStructure)
      DrawerEntry(
        icon: Icons.add_circle_outline,
        label: 'Add subject',
        onTap: () => act(
          'addSubject',
          AppRoutes.registrarStructure,
          'structure',
          onAddSubject,
        ),
      ),
    if (access.canSeeAcademic)
      entry(Icons.calendar_month, 'Timetables', 'timetables',
          AppRoutes.registrarTimetables),
    if (access.canEnterCoursework)
      entry(Icons.grading, 'Coursework', 'coursework',
          AppRoutes.registrarCoursework),
    if (access.canRecordAttendance)
      entry(Icons.event_available, 'Attendance', 'attendance',
          AppRoutes.registrarAttendance),
    if (access.isRegistrarDuty)
      entry(Icons.event, 'Semester calendar', 'semester-calendar',
          AppRoutes.registrarSemesterCalendar),
    if (access.isRegistrarDuty)
      entry(Icons.event_available, 'Circular dates', 'circular-dates',
          AppRoutes.registrarCircularDates),
    if (access.isRegistrarDuty)
      entry(Icons.fact_check, 'Publish results', 'publish-results',
          AppRoutes.registrarPublishResults),
    if (access.canSeeTeachingProgress)
      entry(Icons.trending_up, 'Teaching progress', 'progress',
          AppRoutes.teachingProgress),
  ];
}
