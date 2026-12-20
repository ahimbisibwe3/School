import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/academic_report.dart';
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
import '../../../data/repositories/staff_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_loading_indicator.dart';

part 'release_report_screen_load_figures.dart';
part 'release_report_screen_figures.dart';
part 'release_report_screen_release.dart';

/// The Principal or Deputy reviews the figures of a report for a period (the
/// academic, financial, discipline or student lifecycle report), adds a note
/// and releases them to the Directors. A release never changes; releasing again
/// makes the next version.
class ReleaseReportScreen extends StatefulWidget {
  const ReleaseReportScreen({super.key});

  @override
  State<ReleaseReportScreen> createState() => _ReleaseReportScreenState();
}

class _ReleaseReportScreenState extends State<ReleaseReportScreen> {
  final _reports = DirectorReportRepository();
  final _note = TextEditingController();
  /// The reports built so far; the others come later.
  static const _types = [
    DirectorReportType.academic,
    DirectorReportType.financial,
    DirectorReportType.discipline,
    DirectorReportType.lifecycle,
    DirectorReportType.staff,
  ];

  late final _students = StudentRepository().watchAllStudents().first;
  late final _cases = DisciplineRepository().watchAllCases().first;
  late final _pending = DisciplineReportRepository().watchPending().first;
  late final _fees = FeeRepository().watchAll().first;
  late final _changes = LifecycleLogRepository().all();
  late final _staff = StaffRepository().watchAllStaff().first;
  late final _tutors = TutorRepository().watchAllTutors().first;
  late final Stream<List<DirectorReport>> _released = _reports.watchAll();
  late final List<String> _periods = ReportPeriod.options(DateTime.now());
  late String _period = ReportPeriod.of(DateTime.now());
  DirectorReportType _type = DirectorReportType.academic;
  late Future<Map<String, int>> _figures = _loadFigures();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report to Directors')),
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
            final figures = loaded.data!;
            return StreamBuilder<List<DirectorReport>>(
              stream: _released,
              builder: (context, released) {
                final existing = released.data ?? const <DirectorReport>[];
                final mine = [
                  for (final r in existing)
                    if (r.type == _type && r.period == _period)
                      r,
                ]..sort((a, b) => b.version.compareTo(a.version));
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ..._selectors(),
                    const SizedBox(height: 16),
                    ..._figureRows(context, figures),
                    const SizedBox(height: 8),
                    ..._releaseSection(figures, existing, mine),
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
