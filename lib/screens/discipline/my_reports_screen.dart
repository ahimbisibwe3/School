import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/discipline_report.dart';
import '../../data/repositories/discipline_report_repository.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/discipline/report_card.dart';
import 'report_dialog.dart';

/// A staff member's or tutor's own reports, and the way to send one.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  final _repository = DisciplineReportRepository();
  late final _reports = _repository.watchMine();

  Future<void> _report() async {
    final auth = context.read<AuthProvider>();
    final staff = auth.staffAccount;
    final name = staff?.name ?? auth.tutorAccount?.name;
    if (name == null) return;
    final sent = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReportDialog(
        repository: _repository,
        name: name,
        role: staff?.role.name ?? 'tutor',
      ),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report sent to the Registrar.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discipline reports')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _report,
        icon: const Icon(Icons.add),
        label: const Text('Report a case'),
      ),
      body: StreamBuilder<List<DisciplineReport>>(
        stream: _reports,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const AppErrorDisplay(
              failure: UnknownFailure('Could not load your reports.'),
            );
          }
          final reports = snapshot.data;
          if (reports == null) return const AppLoadingIndicator();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              if (reports.isEmpty) const Text('You have sent no reports.'),
              for (final r in reports) ReportCard(report: r),
            ],
          );
        },
      ),
    );
  }
}
