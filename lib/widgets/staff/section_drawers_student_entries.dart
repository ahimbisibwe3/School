part of 'section_drawers.dart';

List<DrawerEntry> _studentEntries(
  BuildContext context,
  StaffAccess access,
  _GoTo go,
  _EntryBuilder entry,
) {
  // Bursar side uses fees; others the student list.
  final bursarOnly = access.isBursarDuty && !access.isRegistrarDuty;

  // The Registrar and his assistants decide discipline reports; everyone
  // else sends them.
  final disciplineEntry = access.canDecideDiscipline
      ? entry(AppIcons.balanceScale, 'Discipline inbox', 'discipline-inbox',
          AppRoutes.disciplineInbox)
      : DrawerEntry(
          icon: AppIcons.balanceScale,
          label: 'Discipline reports',
          onTap: () => go(AppRoutes.myReports, 'reports'),
        );

  // Everything about students.
  return !access.canSeeStudents
      ? <DrawerEntry>[]
      : <DrawerEntry>[
          if (!bursarOnly)
            entry(AppIcons.conferenceCall, 'All students', 'students',
                AppRoutes.registrarStudents),
          // Many students to one hospital at once.
          if (access.isRegistrarDuty)
            entry(AppIcons.hospital, 'Place students',
                'place-students', AppRoutes.registrarPlaceStudents),
          if (access.canManageIntakes)
            entry(AppIcons.identificationCard, 'Admission applications',
                'admissions', AppRoutes.registrarAdmissions),
          if (access.isBursarDuty)
            entry(AppIcons.moneyWithWings, 'Application fees', 'application-fees',
                AppRoutes.bursarAdmissions),
          if (access.canReenterStudents)
            entry(Icons.login, 'Re-entry', 'reentry',
                AppRoutes.registrarReentry),
          if (access.isRegistrarDuty)
            DrawerEntry(
              icon: Icons.sync_alt,
              label: 'Changes by the Bursar',
              unread: StudentContactRepository().unreadFor(Office.registrar),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const OfficeAlertsScreen(viewer: Office.registrar),
                ),
              ),
            ),
          if (access.isBursarDuty)
            DrawerEntry(
              icon: Icons.sync_alt,
              label: 'Changes by the Registrar',
              unread: StudentContactRepository().unreadFor(Office.bursar),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const OfficeAlertsScreen(viewer: Office.bursar),
                ),
              ),
            ),
          if (access.canSeeFees && !access.isBursar)
            entry(AppIcons.moneyWithWings, 'Student fees', 'fees',
                AppRoutes.principalFees),
          if (access.isBursarDuty)
            entry(AppIcons.moneyWithWings, 'Student fees', 'fees',
                AppRoutes.bursarFees),
          // The Bursar and assistants; an assistant's change goes for approval.
          if (access.isBursarDuty)
            entry(AppIcons.pageFacingUp, 'Circulars', 'circulars',
                AppRoutes.bursarCirculars),
          // The Bursar and assistants (an assistant's save may go for approval).
          if (access.isBursarDuty)
            entry(AppIcons.conferenceCall, 'Class tuition', 'class-tuition',
                AppRoutes.bursarBulk),
          if (access.canManageResultAccess)
            entry(AppIcons.checkBoxWithCheck, 'UHPAB result access', 'results-access',
                AppRoutes.bursarResultAccess),
          disciplineEntry,
          if (access.isRegistrarDuty || access.isPrincipalLevel)
            DrawerEntry(
              icon: AppIcons.comments,
              label: 'Student questions',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AllQuestionsScreen(),
                ),
              ),
            ),
        ];
}
