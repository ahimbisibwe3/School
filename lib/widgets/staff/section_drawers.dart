import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_routes.dart';
import '../../core/utils/staff_access.dart';
import '../../screens/questions/all_questions_screen.dart';
import '../../data/models/office_alert.dart';
import '../../data/repositories/student_contact_repository.dart';
import 'office_alerts_screen.dart';
import 'staff_drawer.dart';

part 'section_drawers_app_drawer.dart';
part 'section_drawers_staff_entries.dart';
part 'section_drawers_student_entries.dart';
part 'section_drawers_academic_entries.dart';
part 'section_drawers_sections.dart';

/// Home: the sections of the app.
StaffDrawer homeDrawer(BuildContext context) =>
    appDrawer(context, onHome: true);

/// [current]: structure, content or timetables.
StaffDrawer academicDrawer(
  BuildContext context, {
  required String current,
  VoidCallback? onAddSubject,
}) =>
    appDrawer(context, current: current, onAddSubject: onAddSubject);

/// The Students screen. [onRegister] opens the registration panel there.
StaffDrawer studentsDrawer(BuildContext context, {VoidCallback? onRegister}) =>
    appDrawer(context, current: 'students', onRegisterStudent: onRegister);

/// The student fee records.
StaffDrawer feesDrawer(BuildContext context, {required bool readOnly}) =>
    appDrawer(context, current: 'fees');

/// Screens with no section actions of their own.
StaffDrawer basicDrawer(BuildContext context, {String? title}) =>
    appDrawer(context, current: title == 'Tutors' ? 'tutors' : null);
