// ignore_for_file: invalid_use_of_protected_member

part of 'release_report_screen.dart';

String _isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

extension _ReportFigures on _ReleaseReportScreenState {
  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    final current = (start ? _from : _to) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _from = picked;
      } else {
        _to = picked;
      }
      _figures = _recount();
    });
  }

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

  List<Widget> _figureEditor(BuildContext context) {
    final known = DirectorReportType.known(_countedFor ?? '');
    return [
      Text(
        known == null
            ? 'Figures'
            : switch (known) {
                DirectorReportType.discipline ||
                DirectorReportType.lifecycle =>
                  'Figures counted for the dates above',
                _ => 'Figures (counted now)',
              },
        style: Theme.of(context).textTheme.titleMedium,
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          known == null
              ? 'There is nothing to count for this report. Add your own lines.'
              : 'Counted from the records. Change, remove or add any line; '
                  'the Directors are told which lines you changed.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
      for (var i = 0; i < _lines.length; i++)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _lines[i].name,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Line',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 96,
              child: TextField(
                controller: _lines[i].value,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Number',
                  counterText: '',
                ),
              ),
            ),
            IconButton(
              tooltip: 'Remove this line',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => setState(() {
                _lines.removeAt(i).dispose();
              }),
            ),
          ],
        ),
      Row(
        children: [
          TextButton.icon(
            onPressed: _lines.length >= 80
                ? null
                : () => setState(() => _lines.add(_FigureLine('', null))),
            icon: const Icon(Icons.add),
            label: const Text('Add a line'),
          ),
          if (_counted.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _figures = _recount()),
              child: const Text('Count again'),
            ),
        ],
      ),
    ];
  }
}
