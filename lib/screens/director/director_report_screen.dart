import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/seen_reports.dart';
import '../../data/models/director_report.dart';

/// One released report. Older versions stay readable below the newest.
class DirectorReportScreen extends StatefulWidget {
  /// Every version of the report, newest first.
  final List<DirectorReport> versions;

  const DirectorReportScreen({super.key, required this.versions});

  @override
  State<DirectorReportScreen> createState() => _DirectorReportScreenState();
}

class _DirectorReportScreenState extends State<DirectorReportScreen> {
  @override
  void initState() {
    super.initState();
    SeenReports.mark(widget.versions.first.id);
  }

  @override
  Widget build(BuildContext context) {
    final versions = widget.versions;
    final latest = versions.first;
    return Scaffold(
      appBar: AppBar(title: Text(latest.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (var i = 0; i < versions.length; i++) ...[
              _Version(report: versions[i], isLatest: i == 0),
              if (i < versions.length - 1) const Divider(height: 32),
            ],
          ],
        ),
      ),
    );
  }
}

class _Version extends StatelessWidget {
  final DirectorReport report;
  final bool isLatest;

  const _Version({required this.report, required this.isLatest});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isLatest
              ? 'Version ${report.version} (latest)'
              : 'Version ${report.version} (replaced)',
          style: text.titleMedium,
        ),
        Text(
          'Released by ${report.releasedByName}',
          style: text.bodySmall,
        ),
        if (report.preparedBy != null)
          Text(
            'Prepared by ${report.preparedBy!.line()} (typed signature)',
            style: text.bodySmall,
          ),
        if (report.verifiedBy != null)
          Text(
            'Verified by ${report.verifiedBy!.line()}',
            style: text.bodySmall,
          ),
        const SizedBox(height: 12),
        if (report.from != null || report.to != null)
          Text(
            'Covers ${report.from ?? 'the start'} to ${report.to ?? 'now'}',
            style: text.bodySmall,
          ),
        if (report.adjusted.isNotEmpty)
          Text(
            'Changed by the Principal from the counted figures: '
            '${report.adjusted.join(', ')}',
            style: text.bodySmall,
          ),
        const SizedBox(height: 12),
        if (report.note.isNotEmpty) ...[
          Text(report.note),
          const SizedBox(height: 12),
        ],
        for (final e in report.figures.entries)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(e.key),
            trailing: Text(
              e.value is num
                  ? NumberFormat.decimalPattern('en_US').format(e.value)
                  : '${e.value}',
            ),
          ),
      ],
    );
  }
}
