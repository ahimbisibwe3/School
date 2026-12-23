import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/utils/last_class.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/class_catalogue.dart' show attendsWithSet;
import '../../../data/models/coursework.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/coursework_repository.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../providers/enrolled_students_provider.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/forms/academic_structure_picker.dart';
import 'coursework_row.dart';

part 'coursework_form.dart';
part 'coursework_actions.dart';
part 'coursework_loading.dart';
part 'coursework_actions_publish.dart';
part 'coursework_form_build_subject_picker.dart';
part 'coursework_form_build_row.dart';
part 'coursework_screen_dirty.dart';

/// Enter, draft, publish and recall coursework.
class CourseworkScreen extends StatefulWidget {
  /// Opens straight on this course unit, without the class picker.
  final Subject? subject;

  /// With [subject], lists only this student.
  final String? admissionNumber;

  /// The set whose class was chosen; only that set (and retake students who
  /// attend with it) is listed. Null lists every set in the class.
  final num? setNumber;

  const CourseworkScreen({
    super.key,
    this.subject,
    this.admissionNumber,
    this.setNumber,
  });

  @override
  State<CourseworkScreen> createState() => _CourseworkScreenState();
}

class _CourseworkScreenState extends State<CourseworkScreen> {
  final _repository = CourseworkRepository();

  /// Principal level may look; only the Registrar and assistants change.
  late final bool _canEdit = context.read<AuthProvider>().hasRegistrarDuty;

  ProgramType? _track;
  int? _year;
  int? _semester;
  Subject? _subject;
  Future<List<Subject>>? _subjects;
  List<CourseworkRow>? _rows;
  AppFailure? _error;
  bool _busy = false;

  /// Counts class list loads, so that a slow one cannot replace a newer one.
  int _load = 0;

  @override
  void initState() {
    super.initState();
    final subject = widget.subject;
    if (subject == null) {
      _restoreLast();
      return;
    }
    _track = subject.programType;
    _year = subject.year;
    _semester = subject.semester;
    _loadClass(subject);
  }


  int _pickerGen = 0;

  /// Opens at the class and course unit last used here. The Registrar may
  /// pick another.
  Future<void> _restoreLast() async {
    final last = await LastClass.read('coursework');
    if (last == null || !mounted) return;
    final subjects =
        StructureRepository().watchSubjectsForTrack(last.track).first;
    setState(() {
      _track = last.track;
      _year = last.year;
      _semester = last.semester;
      _subjects = subjects;
      _pickerGen++;
    });
    final id = last.subjectId;
    if (id == null) return;
    try {
      final unit = (await subjects).where((s) => s.id == id).firstOrNull;
      if (unit != null && mounted && _subject == null) _loadClass(unit);
    } catch (_) {
      // The units cannot be read now; the Registrar picks one.
    }
  }

  @override
  void dispose() {
    _disposeRows(_rows);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return PopScope(
      canPop: !_dirty && !_busy,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _busy) return;
        final navigator = Navigator.of(context);
        if (await _confirmDiscard() && mounted) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Coursework'),
          actions: [
            if (_canEdit && rows != null && rows.isNotEmpty)
              PopupMenuButton<String>(
                enabled: !_busy,
                onSelected: (_) => _recall(rows),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'recall',
                    child: Text('Recall all published'),
                  ),
                ],
              ),
          ],
        ),
        body: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: 1 + (rows?.length ?? 0),
          itemBuilder: (context, i) =>
              i == 0 ? _buildHeader() : _buildRow(rows![i - 1]),
        ),
        bottomNavigationBar: !_canEdit || rows == null || rows.isEmpty
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_dirty)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text('Save your marks to change class.'),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _busy ? null : _saveDrafts,
                              child: const Text('Save draft'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _busy ? null : _publish,
                              child: const Text('Publish'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
