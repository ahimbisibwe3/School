import 'package:material_ui/material_ui.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/constants/course_catalogue.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/forms/academic_structure_picker.dart';
import '../../../core/utils/staff_access.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import 'name_dialog.dart';
import 'add_subject_dialog.dart';
import 'subject_topics_dialog.dart';
import 'subject_tutors.dart';

part 'structure_lists.dart';
part 'admin_structure_actions.dart';
part 'admin_structure_screen_ask_name.dart';
part 'structure_lists_heading.dart';
part 'structure_subject_rows.dart';

/// Registrar builds subjects; the list follows the selected track.
class AdminStructureScreen extends StatefulWidget {
  const AdminStructureScreen({super.key});

  @override
  State<AdminStructureScreen> createState() => _AdminStructureScreenState();
}

class _AdminStructureScreenState extends State<AdminStructureScreen> {
  final _repository = StructureRepository();

  ProgramType? _selectedTrack;
  int? _selectedYear;
  int? _selectedSemester;

  /// True while the catalogue units are being added.
  bool _isSubmitting = false;

  /// Names changed before adding, and units left out, by course code.
  final Map<String, String> _renamed = {};
  final Set<String> _skipped = {};

  /// Kept so that typing or ticking does not reload the list.
  Stream<List<Subject>>? _subjects;
  ProgramType? _subjectsTrack;

  /// Where the Add subject button has been dragged to; null until moved.
  Offset? _addButtonAt;

  @override
  Widget build(BuildContext context) {
    final track = _selectedTrack;
    if (track != null && track != _subjectsTrack) {
      _subjectsTrack = track;
      _subjects = _repository.watchSubjectsForTrack(track);
    }
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Academic Structure'),
      ),
      drawer: academicDrawer(
        context,
        current: 'structure',
      ),
      body: LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            _structureBody(),
            if (StaffAccess.of(context).canEditStructure)
              _movableAddSubject(box),
          ],
        ),
      ),
    );
  }

  Widget _structureBody() {
    return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Class',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AcademicStructurePicker(
                        initialTrack: _selectedTrack,
                        initialYear: _selectedYear,
                        initialSemester: _selectedSemester,
                        onChanged: (track, year, semester) {
                          setState(() {
                            _selectedTrack = track;
                            _selectedYear = year;
                            _selectedSemester = semester;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            _buildSubjectList(),
            // Room under the list for the Add subject button.
            const SizedBox(height: 88),
          ],
        ),
    );
  }
}
