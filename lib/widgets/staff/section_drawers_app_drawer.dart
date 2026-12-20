part of 'section_drawers.dart';

/// Staff drawer, filtered by StaffAccess. [current] highlights; [onHome] pushes
/// instead of replacing. Callbacks run on the owning screen, else via
/// DrawerActions.
StaffDrawer appDrawer(
  BuildContext context, {
  String? current,
  bool onHome = false,
  VoidCallback? onAddStaff,
  VoidCallback? onPositions,
  VoidCallback? onRegisterStudent,
  VoidCallback? onAddSubject,
}) {
  final access = StaffAccess.of(context);

  void go(String route, String id) {
    if (current == id) return;
    if (onHome) {
      context.push(route);
    } else {
      context.pushReplacement(route);
    }
  }

  void act(String name, String route, String id, VoidCallback? local) {
    if (local != null) {
      local();
      return;
    }
    DrawerActions.request(name);
    go(route, id);
  }

  DrawerEntry entry(IconData icon, String label, String id, String route) =>
      DrawerEntry(
        icon: icon,
        label: label,
        selected: current == id,
        onTap: () => go(route, id),
      );

  final staffEntries =
      _staffEntries(access, entry, act, onAddStaff, onPositions);
  final studentEntries =
      _studentEntries(context, access, go, act, entry, onRegisterStudent);
  final tutorEntries = _tutorEntries(access, entry);
  final academicEntries = _academicEntries(access, entry, act, onAddSubject);
  final sections = _drawerSections(access, current, go, staffEntries,
      studentEntries, tutorEntries, academicEntries);

  String? open;
  for (final section in sections) {
    if (section.selected && section.entries.isNotEmpty) open = section.label;
  }

  return StaffDrawer(sections: sections, openSection: open, showHome: !onHome);
}
