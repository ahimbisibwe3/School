import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/save_file.dart';
import '../../../core/utils/admission_number.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/admission.dart';
import '../../../data/services/admission_api.dart';
import '../../registrar/admissions/admission_detail_screen.dart';
import '../../../data/services/student_account_api.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/coursework.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/timetable.dart';
import '../../../data/repositories/attendance_repository.dart';
import '../../../data/repositories/coursework_repository.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/repositories/student_bio_repository.dart';
import '../../../data/repositories/timetable_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../core/utils/staff_access.dart';
import '../../../data/models/intake.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/attendance/attendance_list.dart';
import '../../../widgets/coursework/coursework_list.dart';
import '../../../widgets/profile/student_avatar.dart';
import '../../registrar/bio/official_photo.dart';
import '../../staff/notices/staff_notice_screen.dart';
import '../../../core/utils/htin.dart';
import '../../../data/repositories/uhpab_codes_repository.dart';
import 'student_account_section.dart';
import 'student_suspend_dialog.dart';
import 'student_interview_section.dart';
import '../../../data/models/student_status.dart';
import 'student_status_change.dart';
import 'student_set_dialog.dart';
import '../../registrar/results/results_screen.dart';

part 'student_detail_views.dart';
part 'student_detail_actions.dart';
part 'student_detail_sections.dart';
part 'student_detail_profile_children.dart';
part 'student_detail_study_children.dart';
part 'student_detail_record_children.dart';
part 'student_detail_actions_upload_document.dart';
part 'student_detail_actions_actions_menu.dart';
part 'student_detail_profile_children_view_application.dart';
part 'student_detail_study_children_documents_children.dart';

/// Read-only student detail. Tuition: Principal level only.
class StudentDetailScreen extends StatefulWidget {
  final StudentRecord student;
  const StudentDetailScreen({super.key, required this.student});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  /// The set and HTIN after an edit here (the record itself is fixed).
  bool _setEdited = false;

  /// Looking up this student's application (View application).
  bool _findingApplication = false;
  num? _editedSet;
  String? _editedHtin;

  late final bool _showFees =
      context.read<AuthProvider>().resolvedRole?.isPrincipalLevel ?? false;
  late final bool _canUpload = switch (context.read<AuthProvider>().resolvedRole) {
    UserRole.staffMember || UserRole.registrar || UserRole.bursar => true,
    _ => false,
  };
  late Future<List<Map<String, dynamic>>>? _documents =
      _canUpload ? _loadDocuments() : null;
  late Future<Map<String, String>> _bio = _loadBio();
  late final _subjects = _loadSubjects();
  late final _timetables = _loadTimetables();
  late final _coursework = CourseworkRepository().forStudent(_student.admissionNumber);
  late final _attendance = AttendanceRepository().watch(_student.admissionNumber).first;
  late final _fees =
      _showFees ? FeeRepository().recordsForStudent(_student.admissionNumber) : null;

  @override
  Widget build(BuildContext context) {
    final status = _student.status.label;
    // Tuition stays with Principal level only; nothing else changes by role.
    final tabs = <(String, List<Widget> Function())>[
      ('Bio data', () => _bioChildren(context)),
      // Sign-in controls: activation code, reset, block.
      if (_canSendLink)
        ('Account', () => [
              const SizedBox(height: 16),
              StudentAccountSection(
                admissionNumber: _student.admissionNumber,
                senior: _canManageAccount,
              ),
            ]),
      ('Admission', () => _admissionChildren(context, status)),
      ('Subjects', () => _subjectsChildren(context)),
      ('Coursework', () => [
            ..._courseworkChildren(context),
            ..._attendanceChildren(context),
          ]),
      ('UHPAB results', () => _uhpabChildren(context)),
      ('Documents', () => _documentsChildren(context)),
      ('Clinical placements', () => _placementChildren(context)),
      ('Discipline', () => _disciplineChildren(context)),
      ('Movements', () => _movementChildren(context)),
      if (_showFees) ('Tuition', () => _tuitionChildren(context)),
    ];
    return DefaultTabController(
      length: tabs.length,
      initialIndex: 0,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Student'),
          actions: [
            _actionsMenu(context),
          ],
        ),
        body: Column(
          children: [
            _headerRow(context, status),
            // This tab row sits on the page, not in the app bar, so it cannot
            // use the theme's white-on-blue tab colours.
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor:
                  Theme.of(context).colorScheme.onSurfaceVariant,
              indicatorColor: Theme.of(context).colorScheme.primary,
              tabs: [for (final t in tabs) Tab(text: t.$1)],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final t in tabs)
                    ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: t.$2(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
