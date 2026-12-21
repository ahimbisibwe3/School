import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/student_number.dart';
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
import 'student_account_section.dart';
import 'student_set_dialog.dart';
import '../../registrar/results/results_screen.dart';

part 'student_detail_views.dart';
part 'student_detail_actions.dart';
part 'student_detail_sections.dart';
part 'student_detail_profile_children.dart';
part 'student_detail_study_children.dart';
part 'student_detail_record_children.dart';

/// Read-only student detail. Tuition: Principal level only.
class StudentDetailScreen extends StatefulWidget {
  final StudentRecord student;
  const StudentDetailScreen({super.key, required this.student});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  /// The set and UHPAB NSIN after an edit here (the record itself is fixed).
  bool _setEdited = false;
  num? _editedSet;
  String? _editedNsin;

  late final bool _showFees =
      context.read<AuthProvider>().resolvedRole?.isPrincipalLevel ?? false;
  late Future<Map<String, String>> _bio = _loadBio();
  late final _subjects = _loadSubjects();
  late final _timetables = _loadTimetables();
  late final _coursework = CourseworkRepository().forStudent(_student.studentNumber);
  late final _attendance = AttendanceRepository().watch(_student.studentNumber).first;
  late final _fees =
      _showFees ? FeeRepository().recordsForStudent(_student.studentNumber) : null;

  @override
  Widget build(BuildContext context) {
    final status = _student.status.label;
    return Scaffold(
      appBar: AppBar(title: const Text('Student')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ..._identityChildren(context, status),
          ..._bioChildren(context),
          ..._academicChildren(context),
          ..._recordChildren(context),
          ..._timetableChildren(context),
        ],
      ),
    );
  }
}
