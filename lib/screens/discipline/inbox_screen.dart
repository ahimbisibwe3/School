import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/staff_access.dart';
import '../../data/models/discipline_report.dart';
import '../../data/repositories/discipline_report_repository.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/discipline/report_card.dart';
import '../../widgets/staff/section_drawers.dart';
import 'outcome_dialog.dart';

/// Reports waiting for the Registrar.
class DisciplineInboxScreen extends StatefulWidget {
  const DisciplineInboxScreen({super.key});

  @override
  State<DisciplineInboxScreen> createState() => _DisciplineInboxScreenState();
}

class _DisciplineInboxScreenState extends State<DisciplineInboxScreen> {
  final _repository = DisciplineReportRepository();
  late final _pending = _repository.watchPending();

  Future<void> _decide(DisciplineReport report, bool verify) async {
    final name = context.read<AuthProvider>().staffAccount?.name;
    if (name == null) return;
    final outcome = await showDialog<String>(
      context: context,
      builder: (_) => OutcomeDialog(verify: verify),
    );
    if (outcome == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repository.decide(
        report,
        verify: verify,
        outcome: outcome,
        registrarName: name,
      );
      messenger.showSnackBar(SnackBar(
        content: Text(verify ? 'Case verified.' : 'Report ignored and moved to Trash.'),
      ));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discipline inbox')),
      drawer: appDrawer(context, current: 'discipline-inbox'),
      body: StreamBuilder<List<DisciplineReport>>(
        stream: _pending,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const AppErrorDisplay(
              failure: UnknownFailure('Could not load the inbox.'),
            );
          }
          final reports = snapshot.data;
          if (reports == null) return const AppLoadingIndicator();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (reports.isEmpty) const Text('No reports are waiting.'),
              for (final r in reports)
                ReportCard(
                  key: ValueKey(r.id),
                  report: r,
                  actions: [
                    if (StaffAccess.of(context).canIgnoreDisciplineReports)
                      TextButton(
                        onPressed: () => _decide(r, false),
                        child: const Text('Ignore'),
                      ),
                    FilledButton(
                      onPressed: () => _decide(r, true),
                      child: const Text('Verify'),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
