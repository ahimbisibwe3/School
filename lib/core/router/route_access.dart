import 'app_routes.dart';
import '../constants/user_role.dart';

/// Senior Bursar only.
bool bursarSeniorOnly(String path) =>
    path.startsWith(AppRoutes.bursarBulk);

/// Screens a Registrar assistant may open.
bool registrarAssistantMay(String path) =>
    path.startsWith(AppRoutes.registrarStudents) ||
    path.startsWith(AppRoutes.signedDocuments) ||
    path.startsWith(AppRoutes.registrarCoursework) ||
    path.startsWith(AppRoutes.registrarAttendance) ||
    path.startsWith(AppRoutes.registrarStudentNumber) ||
    path == AppRoutes.disciplineInbox ||
    path.startsWith(AppRoutes.registrarIntakes) ||
    path == AppRoutes.registrarAdmissions ||
    path.startsWith(AppRoutes.registrarReentry) ||
    path.startsWith(AppRoutes.registrarTutors) ||
    path.startsWith(AppRoutes.registrarDepartedTutors) ||
    path.startsWith(AppRoutes.registrarStructure) ||
    path.startsWith(AppRoutes.registrarTimetables) ||
    path == AppRoutes.registrarSemesterCalendar ||
    path == AppRoutes.registrarCircularDates ||
    path == AppRoutes.registrarPublishResults;

/// Where a signed-in staff member lands after login.
String staffHomeFor(UserRole role) {
  switch (role) {
    case UserRole.director:
      return AppRoutes.directorHome;
    case UserRole.principal:
    case UserRole.deputyPrincipal:
      return AppRoutes.principalDashboard;
    case UserRole.registrar:
      return AppRoutes.registrarDashboard;
    case UserRole.bursar:
      return AppRoutes.bursarDashboard;
    case UserRole.staffMember:
      return AppRoutes.staffHome;
    case UserRole.tutor:
    case UserRole.student:
      return AppRoutes.staffLogin;
  }
}
