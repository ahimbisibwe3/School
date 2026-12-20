part of 'director_reports_screen.dart';

extension _DirectorReportsScreenStateSection on _DirectorReportsScreenState {
  List<Widget> _section(
    BuildContext context,
    DirectorReportType type,
    List<DirectorReport> all,
  ) {
    final ofType = [
      for (final r in all)
        if (r.type == type) r,
    ];
    if (ofType.isEmpty) return const [];
    final latest = DirectorReport.latestPerPeriod(ofType);
    final missing =
        DirectorReport.missingPeriods(latest.map((r) => r.period));
    return [
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Text(
          type.label,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      for (final period in {
        ...latest.map((r) => r.period),
        ...missing,
      }.toList()
        ..sort((a, b) => b.compareTo(a)))
        _row(context, period, ofType, missing.contains(period)),
    ];
  }
}
