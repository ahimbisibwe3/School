import 'package:material_ui/material_ui.dart';

import '../../data/models/discipline_report.dart';

/// One report. [actions] holds the Registrar's buttons.
class ReportCard extends StatelessWidget {
  final DisciplineReport report;
  final List<Widget> actions;

  const ReportCard({super.key, required this.report, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Text(report.offence),
            subtitle: Text([
              '${report.studentName} · ${report.admissionNumber}',
              '${report.date} · reported by ${report.reportedByName}',
              if (report.action.isNotEmpty) 'Action: ${report.action}',
              report.state.label,
              if (report.outcome.isNotEmpty) 'Registrar: ${report.outcome}',
            ].join('\n')),
          ),
          if (actions.isNotEmpty)
            OverflowBar(alignment: MainAxisAlignment.end, children: actions),
        ],
      ),
    );
  }
}
