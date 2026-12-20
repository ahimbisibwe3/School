import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/router/app_routes.dart';
import 'staff_drawer.dart';

/// The Director drawer's rows, in order: Profile, School profile, Directors,
/// Principal, Principal and approvals, Reports. Notices is added after them
/// by [StaffDrawer]. [current] highlights its row and tapping it does
/// nothing; any other row calls [onGo] with its route.
List<DrawerSection> directorSections({
  String? current,
  required void Function(String route) onGo,
}) {
  DrawerSection section(IconData icon, String label, String id, String route) =>
      DrawerSection(
        icon: icon,
        label: label,
        selected: current == id,
        onTap: () {
          if (current != id) onGo(route);
        },
      );

  return [
    section(Icons.person_outline, 'Profile', 'profile',
        AppRoutes.directorProfile),
    section(Icons.apartment, 'School profile', 'school',
        AppRoutes.directorSchool),
    section(Icons.group_outlined, 'Directors', 'directors',
        AppRoutes.directorDirectors),
    section(Icons.badge_outlined, 'Principal and Deputy', 'principal-info',
        AppRoutes.directorPrincipalInfo),
    section(Icons.gavel, 'Principal and approvals', 'principal',
        AppRoutes.directorPrincipal),
    section(Icons.groups_outlined, 'Staff and tutors', 'staff',
        AppRoutes.directorStaff),
    section(Icons.assessment_outlined, 'Reports', 'reports',
        AppRoutes.directorReports),
  ];
}

/// Director drawer. [onHome] is the home screen: rows are pushed (not
/// replaced) and the Home row is hidden.
StaffDrawer directorDrawer(
  BuildContext context, {
  String? current,
  bool onHome = false,
}) {
  return StaffDrawer(
    sections: directorSections(
      current: current,
      onGo: (route) =>
          onHome ? context.push(route) : context.pushReplacement(route),
    ),
    showHome: !onHome,
    noticesLast: true,
  );
}
