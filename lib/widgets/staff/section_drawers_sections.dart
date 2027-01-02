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
    // A custom position's own sending, the Nurse's included.
    if (access.hasNoRoles || access.isNurse) ...[
      DrawerSection(
        icon: Icons.campaign_outlined,
        label: 'Notice to students',
        onTap: () => go(AppRoutes.staffStudentNotice, 'studentNotice'),
      ),
      DrawerSection(
        icon: Icons.mail_outline,
        label: 'Message the office',
        onTap: () => go(AppRoutes.notificationCompose, 'officeMessage'),
      ),
    ],
    // The work queue comes first.
    if (access.takesPartInApprovals)
      DrawerSection(
        icon: AppIcons.checkMarkButton,
        label: access.senior == null && !access.canManageStaff
            ? 'My requests'
            : 'Approvals',
        selected: current == 'approvals',
        onTap: () => go(AppRoutes.approvals, 'approvals'),
      ),
    // The Registrar and the Bursar suspend or reactivate their assistants.
    if (access.canSuspendAssistants)
      DrawerSection(
        icon: AppIcons.officeWorker,
        label: access.isRegistrar ? 'My deputies' : 'My assistants',
        selected: current == 'assistants',
        onTap: () => go(AppRoutes.myAssistants, 'assistants'),
      ),
    if (access.canManageStaff)
      DrawerSection(
        icon: AppIcons.identificationCard,
        label: 'All staff',
        selected: current == 'staff',
        onTap: () => go(AppRoutes.principalStaff, 'staff'),
      ),
    if (access.canManageStaff)
      DrawerSection(
        icon: AppIcons.barChart,
        label: 'Reports to Directors',
        selected: current == 'reports',
        onTap: () => go(AppRoutes.principalReports, 'reports'),
      ),
    if (access.canManageStaff)
      DrawerSection(
        icon: AppIcons.barChart,
        label: 'Class fee history',
        selected: current == 'classHistory',
        onTap: () => go(AppRoutes.principalClassHistory, 'classHistory'),
      ),
    if (studentEntries.isNotEmpty)
      DrawerSection(
        icon: AppIcons.conferenceCall,
        label: 'Students',
        entries: studentEntries,
        selected: holds(studentEntries),
      ),
    // Principal level finds tutors under All staff; this section is for the
    // Registrar's side, which assigns them.
    if (tutorEntries.isNotEmpty &&
        (access.isRegistrarDuty || !access.canManageStaff))
      DrawerSection(
        icon: AppIcons.graduationCap,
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
        icon: AppIcons.balanceScale,
        label: 'Discipline reports',
        onTap: () => go(AppRoutes.myReports, 'reports'),
      ),
    // The Nurse changes it; the Principal level, Registrar and Bursar read.
    if (access.canSeeDrugStock)
      DrawerSection(
        icon: AppIcons.pill,
        label: 'Drug stock',
        selected: current == 'stock',
        onTap: () => go(AppRoutes.drugStock, 'stock'),
      ),
    // Students' and parents' messages: the Registrar's desk, Principal, Deputy.
    if (access.canUseSuggestionBox)
      DrawerSection(
        icon: AppIcons.lightBulb,
        label: 'Suggestion box',
        selected: current == 'suggestions',
        onTap: () => go(AppRoutes.suggestionBox, 'suggestions'),
      ),
    // Open to all staff, including those with no role yet.
    DrawerSection(
      icon: AppIcons.advertising,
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
