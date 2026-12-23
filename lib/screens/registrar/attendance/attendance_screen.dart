import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/attendance_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/enrolled_students_provider.dart';
import '../../../core/utils/class_catalogue.dart'
    show attendsWithSet, courseOf;
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'attendance_row.dart';

part 'attendance_form.dart';
part 'attendance_form_build_row.dart';
part 'attendance_actions.dart';
part 'attendance_screen_dirty.dart';
part 'attendance_screen_discard_and_leave.dart';

/// Registrar enters one unit's attendance.
class AttendanceScreen extends StatefulWidget {
  /// The unit chosen from the class list.
  final Subject? unit;

  /// The set whose class was chosen. Only that set (and retake students who
  /// attend with it) is listed; null lists every set in the class.
  final num? setNumber;

  const AttendanceScreen({super.key, this.unit, this.setNumber});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _repository = AttendanceRepository();

  /// Principal level may look; only the Registrar and assistants change.
  late final bool _canEdit = context.read<AuthProvider>().hasRegistrarDuty;

  Subject? _subject;
  List<AttendanceRow>? _rows;
  AppFailure? _error;
  bool _busy = false;

  /// Counts class list loads, so that a slow one cannot replace a newer one.
  int _load = 0;


  @override
  void initState() {
    super.initState();
    final unit = widget.unit;
    if (unit == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadClass(unit);
    });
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
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _discardAndLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Attendance')),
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
                  child: ElevatedButton(
                    onPressed: _busy ? null : _save,
                    child: Text(
                      _dirty ? 'Save (needed to change class)' : 'Save',
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
