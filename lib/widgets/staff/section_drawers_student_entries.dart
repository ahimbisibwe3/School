part of 'section_drawers.dart';

List<DrawerEntry> _studentEntries(
  BuildContext context,
  StaffAccess access,
  _GoTo go,
  _Act act,
  _EntryBuilder entry,
  VoidCallback? onRegisterStudent,
) {
  // Bursar side uses fees; others the student list.
  final bursarOnly = access.isBursarDuty && !access.isRegistrarDuty;

  // The Registrar and his assistants decide discipline reports; everyone
  // else sends them.
  final disciplineEntry = access.canDecideDiscipline
      ? entry(Icons.gavel, 'Discipline inbox', 'discipline-inbox',
          AppRoutes.disciplineInbox)
      : DrawerEntry(
          icon: Icons.gavel,
          label: 'Discipline reports',
          onTap: () => go(AppRoutes.myReports, 'reports'),
        );

  // Everything about students.
  return !access.canSeeStudents
      ? <DrawerEntry>[]
      : <DrawerEntry>[
          if (!bursarOnly)
            entry(Icons.people, 'All students', 'students',
                AppRoutes.registrarStudents),
          if (access.canRegisterStudents)
            DrawerEntry(
              icon: Icons.person_add,
              label: 'Register student',
              onTap: () => act(
                'registerStudent',
                AppRoutes.registrarStudents,
                'students',
                onRegisterStudent,
              ),
            ),
          if (access.canSetStudentNumberFormat)
            entry(Icons.pin, 'Student number format', 'student-number',
                AppRoutes.registrarStudentNumber),
          if (access.canManageIntakes)
            entry(Icons.groups, 'Intakes', 'intakes',
                AppRoutes.registrarIntakes),
          if (access.canManageIntakes)
            entry(Icons.assignment_ind, 'Admission applications',
                'admissions', AppRoutes.registrarAdmissions),
          if (access.isBursarDuty)
            entry(Icons.price_check, 'Application fees', 'application-fees',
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
            entry(Icons.payments, 'Student fees', 'fees',
                AppRoutes.principalFees),
          if (access.isBursarDuty)
            entry(Icons.payments, 'Student fees', 'fees',
                AppRoutes.bursarFees),
          // The Bursar and assistants; an assistant's change goes for approval.
          if (access.isBursarDuty)
            entry(Icons.description, 'Circulars', 'circulars',
                AppRoutes.bursarCirculars),
          if (access.isBursar)
            entry(Icons.groups, 'Class tuition', 'class-tuition',
                AppRoutes.bursarBulk),
          if (access.canManageResultAccess)
            entry(Icons.fact_check, 'UHPAB result access', 'results-access',
                AppRoutes.bursarResultAccess),
          disciplineEntry,
          if (access.isRegistrarDuty || access.isPrincipalLevel)
            DrawerEntry(
              icon: Icons.forum,
              label: 'Student questions',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AllQuestionsScreen(),
                ),
              ),
            ),
          if (access.canPrepareDocuments || access.isPrincipalLevel)
            entry(Icons.draw, 'Signed documents', 'signed-documents',
                AppRoutes.signedDocuments),
        ];
}
