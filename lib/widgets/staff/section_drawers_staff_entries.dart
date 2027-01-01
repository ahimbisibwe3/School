part of 'section_drawers.dart';

typedef _EntryBuilder = DrawerEntry Function(
    Object icon, String label, String id, String route);
typedef _GoTo = void Function(String route, String id);
typedef _Act = void Function(
    String name, String route, String id, VoidCallback? local);

List<DrawerEntry> _tutorEntries(StaffAccess access, _EntryBuilder entry) {
  // Everything about tutors.
  return <DrawerEntry>[
    if (access.canSeeTutors)
      entry(AppIcons.graduationCap, 'All tutors', 'tutors', AppRoutes.registrarTutors),
    // Tutors who have left: the Registrar and his assistants review them.
    if (access.canReviewDepartedTutors)
      entry(Icons.person_off, 'Departed tutors', 'departed-tutors',
          AppRoutes.registrarDepartedTutors),
  ];
}
