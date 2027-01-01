import '../../core/constants/user_role.dart';
import '../../core/router/app_routes.dart';
import '../../data/models/notice.dart';

/// Where a notice leads: a route, and the value some screens read as `extra`.
typedef NoticeDestination = ({String path, Object? extra});

/// The screen a notice is about, or null when it is only a message.
/// One place decides this for taps in the list and for push alerts.
NoticeDestination? noticeDestination(Notice notice, UserRole? role) {
  final ref = notice.ref;
  switch (ref?.type) {
    case 'admission_application':
      return (
        path: role == UserRole.bursar
            ? AppRoutes.bursarAdmissions
            : AppRoutes.registrarAdmissions,
        extra: null,
      );
    case 'new_student_fee':
      // A newly admitted student has no fee record until the Bursar adds the
      // payment code; the fees list shows them with none.
      return (path: AppRoutes.bursarFees, extra: null);
    case 'staff_application':
    case 'pending_action':
      return (path: AppRoutes.approvals, extra: null);
    case 'discipline_report':
      // The Registrar is told of a new report; the reporter of its outcome.
      return (
        path: notice.kind == 'discipline_report_filed'
            ? AppRoutes.disciplineInbox
            : AppRoutes.myReports,
        extra: null,
      );
    case 'suggestion':
      return (path: AppRoutes.suggestionBox, extra: ref!.id);
    case 'tutor_marks':
      return (path: AppRoutes.tutorDashboard, extra: null);
    case 'signed_document':
      return (path: AppRoutes.signedDocument, extra: ref!.id);
    case 'drug_stock':
      return (path: AppRoutes.drugStock, extra: null);
    case 'student_question':
      return (path: AppRoutes.tutorSubject, extra: null);
    case 'principal_termination':
    case 'leader_replacement':
    case 'staff_termination':
    case 'director':
      return (path: AppRoutes.directorHome, extra: null);
  }
  switch (notice.kind) {
    case 'trash_reminder':
    case 'trash_cleaned':
      return (path: AppRoutes.registrarTrash, extra: null);
    case 'calendar_missing':
      return (path: AppRoutes.registrarSemesterCalendar, extra: null);
    case 'semester_rollover':
      return (path: AppRoutes.registrarStudents, extra: null);
    case 'approval_request':
      return (path: AppRoutes.approvals, extra: null);
  }
  return null;
}
