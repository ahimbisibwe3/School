part of 'release_report_screen.dart';

extension _ReportFigures on _ReleaseReportScreenState {
  List<Widget> _selectors() {
    return [
      DropdownButtonFormField<DirectorReportType>(
        initialValue: _type,
        decoration: const InputDecoration(labelText: 'Report'),
        items: [
          for (final t in _ReleaseReportScreenState._types)
            DropdownMenuItem(value: t, child: Text(t.label)),
        ],
        onChanged: (t) => _choose(type: t),
      ),
      const SizedBox(height: 16),
      DropdownButtonFormField<String>(
        initialValue: _period,
        decoration: const InputDecoration(labelText: 'Period'),
        items: [
          for (final p in _periods)
            DropdownMenuItem(value: p, child: Text(p)),
        ],
        onChanged: (p) => _choose(period: p),
      ),
    ];
  }

  List<Widget> _figureRows(BuildContext context, Map<String, int> figures) {
    return [
      Text(
        switch (_type) {
          DirectorReportType.discipline ||
          DirectorReportType.lifecycle =>
            '${_type.label} figures for $_period',
          _ => '${_type.label} figures (counted now)',
        },
        style: Theme.of(context).textTheme.titleMedium,
      ),
      for (final e in figures.entries)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(e.key),
          trailing: Text(NumberFormat.decimalPattern('en_US').format(e.value)),
        ),
    ];
  }
}
