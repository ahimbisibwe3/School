// ignore_for_file: invalid_use_of_protected_member
part of 'release_report_screen.dart';

extension _ReportFiguresEditor on _ReleaseReportScreenState {
  void _useWindow(_Window w) {
    setState(() {
      _period.text = w.label;
      _from = w.from;
      _to = w.to;
      _figures = _recount();
    });
  }

  /// The report type changed: count again only when the typed name is a
  /// different built-in type (or stops being one).
  void _typeChanged() {
    final key = DirectorReportType.keyFor(_typeName.text);
    final counts = DirectorReportType.known(key ?? '')?.name;
    if (counts != _countedFor) {
      setState(() => _figures = _recount());
    } else {
      setState(() {});
    }
  }

  List<Widget> _selectors(BuildContext context) {
    return [
      TextField(
        controller: _typeName,
        maxLength: 60,
        decoration: const InputDecoration(labelText: 'Report'),
        onChanged: (_) => _typeChanged(),
      ),
      Wrap(
        spacing: 8,
        children: [
          for (final t in DirectorReportType.values)
            ActionChip(
              label: Text(t.label),
              onPressed: () {
                _typeName.text = t.label;
                _typeChanged();
              },
            ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _period,
        maxLength: 20,
        decoration: const InputDecoration(
          labelText: 'Period',
          helperText: 'Type any name, like 2026-07 or Term 3 2026',
        ),
        onChanged: (_) => setState(() {}),
      ),
      if (_windows.isNotEmpty)
        Wrap(
          spacing: 8,
          children: [
            for (final w in _windows)
              ActionChip(
                label: Text(w.label),
                onPressed: () => _useWindow(w),
              ),
          ],
        ),
      Row(
        children: [
          Expanded(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('From'),
              subtitle: Text(_from == null ? 'Not set' : _isoDay(_from!)),
              onTap: () => _pickDate(start: true),
              trailing: _from == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        _from = null;
                        _figures = _recount();
                      }),
                    ),
            ),
          ),
          Expanded(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('To'),
              subtitle: Text(_to == null ? 'Not set' : _isoDay(_to!)),
              onTap: () => _pickDate(start: false),
              trailing: _to == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        _to = null;
                        _figures = _recount();
                      }),
                    ),
            ),
          ),
        ],
      ),
    ];
  }
}
