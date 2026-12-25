import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/class_catalogue.dart' show attendsWithSet;
import '../../../data/models/coursework.dart';
import '../../../data/models/coursework_settings.dart';
import '../../../data/models/coursework_sheet.dart';
import '../../../data/models/notice.dart';
import '../../../data/repositories/notice_repository.dart';
import '../../../data/repositories/coursework_settings_repository.dart';
import '../../../data/repositories/coursework_sheet_repository.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/coursework_repository.dart';
import '../../../providers/enrolled_students_provider.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'coursework_row.dart';
import 'subject_parts_screen.dart';

part 'coursework_form.dart';
part 'coursework_actions.dart';
part 'coursework_loading.dart';
part 'coursework_actions_publish.dart';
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
  final _sheets = CourseworkSheetRepository();
  CourseworkSettings _settings = CourseworkSettings.defaults;

  /// Every tutor record of this subject, whatever its status.
  Map<String, TutorMark> _tutorAll = {};

  /// Principal level may look; only the Registrar and assistants change.
  late final bool _canEdit = context.read<AuthProvider>().hasRegistrarDuty;

  Subject? _subject;
  List<CourseworkRow>? _rows;
  AppFailure? _error;
  bool _busy = false;

  /// Counts class list loads, so that a slow one cannot replace a newer one.
  int _load = 0;

  @override
  void initState() {
    super.initState();
    final subject = widget.subject;
    if (subject != null) _loadClass(subject);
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
            if (_canEdit && _subject != null)
              IconButton(
                tooltip: 'Parts for this subject',
                icon: const Icon(Icons.tune),
                onPressed: _busy || _dirty
                    ? null
                    : () async {
                        final subject = _subject!;
                        final changed = await Navigator.of(context).push<bool>(
                          MaterialPageRoute<bool>(
                            builder: (_) => SubjectPartsScreen(
                              subjectId: subject.id,
                              subjectName: subject.name,
                            ),
                          ),
                        );
                        if (changed == true && mounted) _loadClass(subject);
                      },
              ),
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
