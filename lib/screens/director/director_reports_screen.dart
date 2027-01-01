import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/director_report.dart';
import '../../data/repositories/director_report_repository.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/staff/director_drawer.dart';
import '../../widgets/staff/staff_drawer.dart';
import 'director_report_screen.dart';

part 'director_reports_screen_section.dart';

/// Reports the Principal has released, one list per kind. A period with no
/// release between the first and the latest shows as missing.
class DirectorReportsScreen extends StatefulWidget {
  const DirectorReportsScreen({super.key});

  @override
  State<DirectorReportsScreen> createState() => _DirectorReportsScreenState();
}

class _DirectorReportsScreenState extends State<DirectorReportsScreen> {
  late final Stream<List<DirectorReport>> _reports =
      DirectorReportRepository().watchAll();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Reports'),
      ),
      drawer: directorDrawer(context, current: 'reports'),
      body: SafeArea(
        child: StreamBuilder<List<DirectorReport>>(
          stream: _reports,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const AppErrorDisplay(
                failure: StaffManagementFailure('Could not load the reports.'),
              );
            }
            if (!snapshot.hasData) return const AppLoadingIndicator();
            final all = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (all.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('No report has been released yet.'),
                  ),
                for (final type in _typeKeys(all))
                  ..._section(context, type, all),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String period,
    List<DirectorReport> ofType,
    bool isMissing,
  ) {
    if (isMissing) {
      return ListTile(
        leading: AppIcon(AppIcons.highPriority, color: Colors.orange.shade800),
        title: Text(period),
        subtitle: const Text('Not released'),
      );
    }
    final versions = [
      for (final r in ofType)
        if (r.period == period) r,
    ]..sort((a, b) => b.version.compareTo(a.version));
    final latest = versions.first;
    return ListTile(
      leading: const AppIcon(AppIcons.pageFacingUp),
      title: Text(latest.title),
      subtitle: Text(
        '$period \u00b7 version ${latest.version}'
        '${latest.releasedAt == null ? '' : ' \u00b7 ${_day(latest.releasedAt!)}'}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DirectorReportScreen(versions: versions),
        ),
      ),
    );
  }

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
