import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/router/app_routes.dart';
import 'staff_drawer.dart';
import '../common/app_icon.dart';

/// The Director drawer's rows, in order: Profile, School profile, Directors,
/// Principal, Staff and tutors, Reports. Notices is added after them
/// by [StaffDrawer]. [current] highlights its row and tapping it does
/// nothing; any other row calls [onGo] with its route.
List<DrawerSection> directorSections({
  String? current,
  required void Function(String route) onGo,
}) {
  DrawerSection section(Object icon, String label, String id, String route) =>
      DrawerSection(
        icon: icon,
        label: label,
        selected: current == id,
        onTap: () {
          if (current != id) onGo(route);
        },
      );

  return [
    section(AppIcons.businessman, 'Profile', 'profile',
        AppRoutes.directorProfile),
    section(AppIcons.graduationCap, 'School profile', 'school',
        AppRoutes.directorSchool),
    section(AppIcons.conferenceCall, 'Directors', 'directors',
        AppRoutes.directorDirectors),
    section(AppIcons.identificationCard, 'Principal', 'principal-info',
        AppRoutes.directorPrincipalInfo),
    section(AppIcons.officeWorker, 'Staff and tutors', 'staff',
        AppRoutes.directorStaff),
    section(AppIcons.barChart, 'Reports', 'reports',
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
