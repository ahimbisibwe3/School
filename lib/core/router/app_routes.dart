/// All route paths; use these, not literals.
class AppRoutes {
  AppRoutes._();

  // Entry
  static const String welcome = '/';
  static const String roleSelect = '/role-select';

  // Timetables and calendars. The Registrar edits; everyone else reads.
  static const String registrarTimetables = '/registrar/timetables';
  static const String registrarTimetableEditPattern =
      '/registrar/timetables/:id';
  static String registrarTimetableEdit(String id) =>
      '/registrar/timetables/$id';
  static const String timetableViewPattern = '/timetable/:id';
  static String timetableView(String id) => '/timetable/$id';
  static const String studentTimetables = '/student/timetables';
  static const String tutorTimetables = '/tutor/timetables';
  static const String tutorSettings = '/tutor/settings';
  static const String tutorProfile = '/tutor/profile';

  // Only routes allowed before the school is set up.
  static const String setupCheck = '/setup/check';
  static const String setup = '/setup';

  // Public space (no login needed to read; staff and tutors can post)
  static const String publicHome = '/public';
  static const String publicPost = '/public/post';
  static const String publicNew = '/public/new';
  static const String publicReview = '/public/review';
  static const String publicEdit = '/public/edit';
  static const String publicHistory = '/public/history';
  static const String publicLog = '/public/log';

  // Staff pick a position, then share one login.
  static const String staffLogin = '/staff/login';
  static const String staffRegister = '/staff/register';
  static const String staffAwaiting = '/staff/awaiting';
  static const String staffHome = '/staff/home';
  static const String staffSettings = '/staff/settings';
  static const String staffProfile = '/staff/profile';
  static const String approvals = '/staff/approvals';
  static const String teachingProgress = '/staff/progress';
  static const String myAssistants = '/staff/assistants';
  static const String staffStudentNotice = '/staff/notice';
  static const String drugStock = '/staff/stock';

  // Notices: any signed-in staff member or tutor.
  static const String notices = '/notices';
  static const String suggestionBox = '/suggestions';
  static const String studentSuggestions = '/student/suggestions';
  static const String notificationCompose = '/notifications/compose';

  // Director: the school's owners; reports only.
  static const String directorHome = '/director/home';
  static const String directorProfile = '/director/profile';
  static const String directorSchool = '/director/school';
  static const String directorDirectors = '/director/directors';
  static const String directorPrincipalInfo = '/director/principal-info';
  static const String directorStaff = '/director/staff';
  static const String directorReports = '/director/reports';

  // Principal
  static const String principalDashboard = '/principal/dashboard';
  static const String principalStaff = '/principal/staff';
  static const String principalFees = '/principal/fees';
  static const String principalArchive = '/principal/archive';
  static const String principalReports = '/principal/reports';
  static const String registrarDepartedTutors = '/registrar/departed-tutors';
  static const String principalFeeRecord = '/principal/fees/record';
  static const String principalClassHistory = '/principal/class-history';

  // Registrar screens; the Principal may view (see router_guard.dart).
  static const String registrarDashboard = '/registrar/dashboard';
  static const String registrarStructure = '/registrar/structure';
  static const String registrarTutors = '/registrar/tutors';
  static const String registrarStudents = '/registrar/students';
  static const String registrarStudentBio = '/registrar/students/bio';
  static const String registrarStudentDetail = '/registrar/students/detail';
  static const String registrarCoursework = '/registrar/coursework';

  // Bursar
  static const String bursarDashboard = '/bursar/dashboard';
  static const String bursarFees = '/bursar/fees';
  static const String bursarAdd = '/bursar/add';
  static const String bursarBulk = '/bursar/class-tuition';
  static const String bursarCirculars = '/bursar/circulars';
  static const String bursarCircularEdit = '/bursar/circulars/edit';
  static const String bursarCircularClass = '/bursar/circulars/class';
  static const String bursarCircularBalances = '/bursar/circulars/balances';
  static const String bursarCircularIssue = '/bursar/circulars/give';
  static const String bursarCircularReminders = '/bursar/circulars/reminders';
  static const String bursarCircularReceipts = '/bursar/circulars/receipts';
  static const String bursarRecord = '/bursar/record';

  // Tutor
  static const String tutorDashboard = '/tutor/dashboard';
  static const String tutorNotAssigned = '/tutor/not-assigned';
  static const String tutorUpload = '/tutor/upload';
  static const String tutorArchive = '/tutor/archive';
  static const String tutorSubject = '/tutor/subject';
  static const String tutorAccountInactive = '/tutor/account-inactive';

  // Student
  static const String studentStart = '/student/start';
  static const String studentDashboard = '/student/dashboard';
  static const String studentSubject = '/student/subject';
  // Outside /student: parents need only the admission number or the payment code.
  static const String studentFees = '/student/fees';
  static const String studentResults = '/student/results';
  static const String studentUhpab = '/student/uhpab';
  static const String studentDiscipline = '/student/discipline';
  static const String studentPlacements = '/student/placements';
  static const String studentAttendance = '/student/attendance';
  static const String registrarAttendance = '/registrar/attendance';
  static const String registrarDocuments = '/registrar/students/documents';
  static const String registrarPlacements = '/registrar/students/placements';
  static const String registrarPlaceStudents = '/registrar/students/place';
  static const String registrarDiscipline = '/registrar/students/discipline';
  static const String disciplineInbox = '/registrar/discipline-inbox';
  static const String registrarTrash = '/registrar/trash';
  static const String signedDocuments = '/registrar/signed-documents';
  static const String signedDocument = '/registrar/signed-documents/view';
  static const String registrarSemesterCalendar =
      '/registrar/semester-calendar';
  static const String registrarCircularDates = '/registrar/circular-dates';
  static const String registrarIntakes = '/registrar/intakes';
  static const String registrarAdmissions = '/registrar/admissions';
  static const String bursarAdmissions = '/bursar/admissions';
  static const String myReports = '/discipline/reports';
  static const String registrarUhpab = '/registrar/students/uhpab';
  static const String registrarUhpabSittings = '/registrar/students/sittings';
  static const String registrarResults = '/registrar/results';
  static const String registrarPublishResults = '/registrar/publish-results';
  static const String registrarReentry = '/registrar/reentry';
  static const String registrarReentryStudent = '/registrar/reentry/student';
  static const String registrarStudentHistory = '/registrar/students/history';
  static const String bursarResultAccess = '/bursar/results-access';
  static const String publicApply = '/public/apply';
  static const String publicApplicationStatus = '/public/application-status';
  static const String studentSettings = '/student/settings';
  static const String studentAccountInactive = '/student/account-inactive';
}
