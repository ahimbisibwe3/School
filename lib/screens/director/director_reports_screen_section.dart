part of 'director_reports_screen.dart';

extension _DirectorReportsScreenStateSection on _DirectorReportsScreenState {
  /// The types that have a release: the built-in ones in their usual order,
  /// then any the Principal named himself, A to Z.
  List<String> _typeKeys(List<DirectorReport> all) {
    final used = {for (final r in all) r.type};
    return [
      for (final t in DirectorReportType.values)
        if (used.contains(t.name)) t.name,
      ...(used.where((k) => DirectorReportType.known(k) == null).toList()
        ..sort()),
    ];
  }

  List<Widget> _section(
    BuildContext context,
    String type,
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
          ofType.first.typeLabel,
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
