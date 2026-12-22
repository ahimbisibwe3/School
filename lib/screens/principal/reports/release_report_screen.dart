import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/academic_report.dart';
import '../../../data/models/semester_calendar.dart';
import '../../../data/models/director_report.dart';
import '../../../data/models/discipline_figures.dart';
import '../../../data/models/financial_figures.dart';
import '../../../data/models/lifecycle_figures.dart';
import '../../../data/models/staff_figures.dart';
import '../../../data/repositories/director_report_repository.dart';
import '../../../data/repositories/discipline_report_repository.dart';
import '../../../data/repositories/discipline_repository.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/repositories/lifecycle_log_repository.dart';
import '../../../data/repositories/semester_calendar_repository.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_loading_indicator.dart';

part 'release_report_screen_load_figures.dart';
part 'release_report_screen_figures.dart';
part 'release_report_screen_release.dart';

/// The Principal or Deputy reviews the figures of a report for a period,
/// changes any of them, adds a note and releases them to the Directors.
/// The report type, the period and its dates are typed in; the built-in
/// types count their figures from the records and the period starts from
/// the school's semester calendar. A release never changes; releasing again
/// makes the next version.
class ReleaseReportScreen extends StatefulWidget {
  const ReleaseReportScreen({super.key});

  @override
  State<ReleaseReportScreen> createState() => _ReleaseReportScreenState();
}

/// One line of the report: a name and a number (a record) or a name and a
/// text (a value) that he can change, remove or add.
class _FigureLine {
  final TextEditingController name;
  final TextEditingController value;
  final bool isText;

  _FigureLine(String name, Object? value, {this.isText = false})
      : name = TextEditingController(text: name),
        value = TextEditingController(text: value?.toString() ?? '');

  void dispose() {
    name.dispose();
    value.dispose();
  }
}

/// A period the school's calendar offers to start from.
typedef _Window = ({String label, DateTime from, DateTime? to});

class _ReleaseReportScreenState extends State<ReleaseReportScreen> {
  final _reports = DirectorReportRepository();
  /// The comments to the Directors, one box each; released as the note.
  final List<TextEditingController> _comments = [];
  final _typeName = TextEditingController(
    text: DirectorReportType.values.first.label,
  );
  final _period = TextEditingController();

  late final _students = StudentRepository().watchAllStudents().first;
  late final _cases = DisciplineRepository().watchAllCases().first;
  late final _pending = DisciplineReportRepository().watchPending().first;
  late final _fees = FeeRepository().watchAll().first;
  late final _changes = LifecycleLogRepository().all();
  late final _staff = StaffRepository().watchAllStaff().first;
  late final _tutors = TutorRepository().watchAllTutors().first;
  late final Stream<List<DirectorReport>> _released = _reports.watchAll();

  /// What the figures were counted as, to tell what was changed.
  Map<String, int> _counted = {};
  List<_FigureLine> _lines = [];

  /// The dates the report covers, and the periods the calendar offers.
  DateTime? _from;
  DateTime? _to;
  List<_Window> _windows = [];

  /// The id key of the type the figures were counted for.
  String? _countedFor;
  late Future<Map<String, int>> _figures = _start();
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _comments) {
      c.dispose();
    }
    _typeName.dispose();
    _period.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report to Directors')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addMenu,
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: SafeArea(
        child: FutureBuilder<Map<String, int>>(
          future: _figures,
          builder: (context, loaded) {
            if (loaded.hasError) {
              return const Center(
                child: Text('Could not load the school records.'),
              );
            }
            if (!loaded.hasData) return const AppLoadingIndicator();
            return StreamBuilder<List<DirectorReport>>(
              stream: _released,
              builder: (context, released) {
                final existing = released.data ?? const <DirectorReport>[];
                final key = DirectorReportType.keyFor(_typeName.text);
                final period = _period.text.trim();
                final mine = [
                  for (final r in existing)
                    if (r.type == key && r.period == period) r,
                ]..sort((a, b) => b.version.compareTo(a.version));
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [
                    ..._selectors(context),
                    const SizedBox(height: 16),
                    ..._figureEditor(context),
                    const SizedBox(height: 8),
                    ..._releaseSection(existing, mine),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
