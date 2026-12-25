part of 'section_drawers.dart';

List<DrawerSection> _drawerSections(
  StaffAccess access,
  String? current,
  _GoTo go,
  List<DrawerEntry> studentEntries,
  List<DrawerEntry> tutorEntries,
  List<DrawerEntry> academicEntries,
) {
  bool holds(List<DrawerEntry> entries) => entries.any((e) => e.selected);

  return <DrawerSection>[
    // The work queue comes first.
    if (access.takesPartInApprovals)
      DrawerSection(
        icon: Icons.task_alt,
        label: access.senior == null && !access.canManageStaff
            ? 'My requests'
            : 'Approvals',
        selected: current == 'approvals',
        onTap: () => go(AppRoutes.approvals, 'approvals'),
      ),
    // The Registrar and the Bursar suspend or reactivate their assistants.
    if (access.canSuspendAssistants)
      DrawerSection(
        icon: Icons.supervisor_account,
        label: 'My assistants',
        selected: current == 'assistants',
        onTap: () => go(AppRoutes.myAssistants, 'assistants'),
      ),
    if (access.canManageStaff)
      DrawerSection(
        icon: Icons.badge,
        label: 'All staff',
        selected: current == 'staff',
        onTap: () => go(AppRoutes.principalStaff, 'staff'),
      ),
    if (access.canManageStaff)
      DrawerSection(
        icon: Icons.assessment_outlined,
        label: 'Reports to Directors',
        selected: current == 'reports',
        onTap: () => go(AppRoutes.principalReports, 'reports'),
      ),
    if (studentEntries.isNotEmpty)
      DrawerSection(
        icon: Icons.people,
        label: 'Students',
        entries: studentEntries,
        selected: holds(studentEntries),
      ),
    if (tutorEntries.isNotEmpty)
      DrawerSection(
        icon: Icons.school,
        label: 'Tutors',
        entries: tutorEntries,
        selected: holds(tutorEntries),
      ),
    if (academicEntries.isNotEmpty)
      DrawerSection(
        icon: Icons.account_tree,
        label: 'Academics',
        entries: academicEntries,
        selected: holds(academicEntries),
      ),
    // Staff with no Students section still send discipline reports.
    if (!access.canSeeStudents)
      DrawerSection(
        icon: Icons.gavel,
        label: 'Discipline reports',
        onTap: () => go(AppRoutes.myReports, 'reports'),
      ),
    // The Nurse changes it; the Principal level, Registrar and Bursar read.
    if (access.canSeeDrugStock)
      DrawerSection(
        icon: Icons.medication_outlined,
        label: 'Drug stock',
        selected: current == 'stock',
        onTap: () => go(AppRoutes.drugStock, 'stock'),
      ),
    // Students' and parents' messages: the Registrar's desk, Principal, Deputy.
    if (access.canUseSuggestionBox)
      DrawerSection(
        icon: Icons.lightbulb_outline,
        label: 'Suggestion box',
        selected: current == 'suggestions',
        onTap: () => go(AppRoutes.suggestionBox, 'suggestions'),
      ),
    // Open to all staff, including those with no role yet.
    DrawerSection(
      icon: Icons.campaign,
      label: 'Public Space',
      onTap: () => go(AppRoutes.publicHome, 'public'),
    ),
    // Last: a system tool, the Registrar's alone.
    if (access.isRegistrar)
      DrawerSection(
        icon: Icons.delete_outline,
        label: 'Trash',
        selected: current == 'trash',
        onTap: () => go(AppRoutes.registrarTrash, 'trash'),
      ),
  ];
}
