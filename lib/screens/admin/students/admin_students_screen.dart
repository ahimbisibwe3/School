import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/student_number.dart';
import '../../../core/utils/student_number_suggester.dart';
import '../../../data/models/intake.dart';
import '../../../data/repositories/intake_repository.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/models/reentry.dart';
import '../../../data/repositories/student_reentry_repository.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/student_status.dart';
import '../../../core/utils/staff_access.dart';
import '../../../data/repositories/student_number_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/profile/student_avatar.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/forms/academic_structure_picker.dart';
import '../../../widgets/forms/app_text_field.dart';
import '../../../core/utils/student_listing.dart';
import '../../../core/utils/student_search.dart';
import '../../../data/models/student_entry.dart';
import '../../../data/repositories/student_directory_repository.dart';
import '../../../widgets/staff/student_search_bar.dart';
import 'student_status_dialog.dart';

part 'student_register_drawer.dart';
part 'student_admission_fields.dart';
part 'student_list.dart';
part 'student_list_empty.dart';
part 'student_list_tile.dart';
part 'admin_students_actions.dart';
part 'admin_students_actions_change_status.dart';
part 'admin_students_screen_open_bio.dart';
part 'student_admission_fields_suggest_number.dart';
part 'admin_students_screen_body.dart';

/// Registrar admits students; the only way records are created.
class AdminStudentsScreen extends StatefulWidget {
  const AdminStudentsScreen({super.key});

  @override
  State<AdminStudentsScreen> createState() => _AdminStudentsScreenState();
}

class _AdminStudentsScreenState extends State<AdminStudentsScreen> {
  final _repository = StudentRepository();
  final _studentNumberController = TextEditingController();
  final _nameController = TextEditingController();
  final _prefixController = TextEditingController();
  final _setController = TextEditingController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late final _intakes = IntakeRepository().watchAll();

  /// Intakes open for admission, as last shown on the form.
  List<Intake> _openIntakes = const [];
  String? _selectedIntakeId;

  bool _showArchived = false;

  /// The shared search box, sort and (for the Principal) fee data. The
  /// Registrar sees a tuition status badge but never amounts.
  String _query = '';
  StudentSort _sort = StudentSort.name;
  bool _sortDescending = false;
  Stream<List<StudentEntry>>? _directory;
  ProgramType? _selectedTrack;
  int? _selectedYear;
  int? _selectedSemester;

  bool _isSubmitting = false;
  AppFailure? _error;

  @override
  void dispose() {
    _studentNumberController.dispose();
    _nameController.dispose();
    _prefixController.dispose();
    _setController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // "Register student" picked from another screen's drawer.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (DrawerActions.take('registerStudent')) {
        _scaffoldKey.currentState?.openEndDrawer();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final canRegisterStudents = StaffAccess.of(context).canRegisterStudents;

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Students'),
        actions: [
          if (canRegisterStudents)
            IconButton(
              icon: const Icon(Icons.person_add),
              tooltip: 'Register student',
              onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
            ),
        ],
      ),
      drawer: studentsDrawer(
        context,
        // Open the end drawer after the menu closes.
        onRegister: canRegisterStudents
            ? () => WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _scaffoldKey.currentState?.openEndDrawer(),
                )
            : null,
      ),
      // Swiping is left to the system's back gesture.
      endDrawerEnableOpenDragGesture: false,
      endDrawer: canRegisterStudents ? _buildRegisterDrawer() : null,
      body: Column(
        children: _searchAndList(),
      ),
    );
  }
}
