part of 'section_drawers.dart';

typedef _EntryBuilder = DrawerEntry Function(
    IconData icon, String label, String id, String route);
typedef _GoTo = void Function(String route, String id);
typedef _Act = void Function(
    String name, String route, String id, VoidCallback? local);

List<DrawerEntry> _staffEntries(
  StaffAccess access,
  _EntryBuilder entry,
  _Act act,
  VoidCallback? onAddStaff,
  VoidCallback? onPositions,
) {
  return <DrawerEntry>[
    entry(Icons.badge, 'All staff', 'staff', AppRoutes.principalStaff),
    if (access.canAddStaff)
      DrawerEntry(
        icon: Icons.person_add,
        label: 'Add staff',
        onTap: () => act(
          'addStaff',
          AppRoutes.principalStaff,
          'staff',
          onAddStaff,
        ),
      ),
    DrawerEntry(
      icon: Icons.list_alt,
      label: 'Positions',
      onTap: () => act(
        'positions',
        AppRoutes.principalStaff,
        'staff',
        onPositions,
      ),
    ),
  ];
}

List<DrawerEntry> _tutorEntries(StaffAccess access, _EntryBuilder entry) {
  // Everything about tutors.
  return <DrawerEntry>[
    if (access.canSeeTutors)
      entry(Icons.school, 'All tutors', 'tutors', AppRoutes.registrarTutors),
    // Tutors who have left: the Registrar and his assistants review them.
    if (access.canReviewDepartedTutors)
      entry(Icons.person_off, 'Departed tutors', 'departed-tutors',
          AppRoutes.registrarDepartedTutors),
  ];
}
