// ignore_for_file: invalid_use_of_protected_member

part of 'release_report_screen.dart';

String _isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

extension _ReportFigures on _ReleaseReportScreenState {
  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    // The last day cannot be chosen before the first day.
    final floor = start ? DateTime(2000) : (_from ?? DateTime(2000));
    var current = (start ? _from : _to) ?? now;
    if (current.isBefore(floor)) current = floor;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: floor,
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null || !mounted) return;
    if (start && _to != null && picked.isAfter(_to!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('The first day must be on or before the last day (${_isoDay(_to!)}).'),
        ),
      );
      return;
    }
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

  static const _maxLines = 80;
  static const _maxComments = 10;

  void _addRecord() {
    if (_lines.length >= _maxLines) return;
    setState(() => _lines.add(_FigureLine('', null)));
  }

  void _addValue() {
    if (_lines.length >= _maxLines) return;
    setState(() => _lines.add(_FigureLine('', null, isText: true)));
  }

  void _addComment() {
    if (_comments.length >= _maxComments) return;
    setState(() => _comments.add(TextEditingController()));
  }

  void _removeLine(int i) => setState(() => _lines.removeAt(i).dispose());

  void _removeComment(int i) =>
      setState(() => _comments.removeAt(i).dispose());

  /// The Add button: a record, a value or a comment.
  Future<void> _addMenu() async {
    final pick = await showModalBottomSheet<int>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.format_list_numbered),
              title: const Text('Add a record'),
              subtitle: const Text('A name with a number'),
              onTap: () => Navigator.pop(sheet, 0),
            ),
            ListTile(
              leading: const Icon(Icons.short_text),
              title: const Text('Add a value'),
              subtitle: const Text('A name with a text'),
              onTap: () => Navigator.pop(sheet, 1),
            ),
            ListTile(
              leading: const Icon(Icons.comment_outlined),
              title: const Text('Add a comment'),
              subtitle: const Text('A comment to the Directors'),
              onTap: () => Navigator.pop(sheet, 2),
            ),
          ],
        ),
      ),
    );
    if (pick == null || !mounted) return;
    switch (pick) {
      case 0:
        _addRecord();
      case 1:
        _addValue();
      default:
        _addComment();
    }
  }

  Widget _lineRow(int i) {
    final line = _lines[i];
    return Row(
      key: ObjectKey(line),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: line.name,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: line.isText ? 'Value name' : 'Record',
              counterText: '',
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: line.isText ? 140 : 96,
          child: TextField(
            controller: line.value,
            maxLength: line.isText ? 120 : null,
            keyboardType:
                line.isText ? TextInputType.text : TextInputType.number,
            decoration: InputDecoration(
              labelText: line.isText ? 'Value' : 'Number',
              counterText: '',
            ),
          ),
        ),
        IconButton(
          tooltip: line.isText ? 'Remove this value' : 'Remove this record',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _removeLine(i),
        ),
      ],
    );
  }

  List<Widget> _figureEditor(BuildContext context) {
    final known = DirectorReportType.known(_countedFor ?? '');
    final title = Theme.of(context).textTheme.titleMedium;
    final small = Theme.of(context).textTheme.bodySmall;
    return [
      Text(
        known == null
            ? 'Records'
            : switch (known) {
                DirectorReportType.discipline ||
                DirectorReportType.lifecycle =>
                  'Records counted for the dates above',
                _ => 'Records (counted now)',
              },
        style: title,
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          known == null
              ? 'There is nothing to count for this report. Add your own '
                  'records.'
              : 'Counted from the records. Change, remove or add any '
                  'record; the Directors are told which ones you changed.',
          style: small,
        ),
      ),
      for (var i = 0; i < _lines.length; i++)
        if (!_lines[i].isText) _lineRow(i),
      Row(
        children: [
          TextButton.icon(
            onPressed: _lines.length >= _maxLines ? null : _addRecord,
            icon: const Icon(Icons.add),
            label: const Text('Add a record'),
          ),
          if (_counted.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _figures = _recount()),
              child: const Text('Count again'),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text('Values', style: title),
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          'Anything written rather than counted, like a rating or a remark '
          'in a few words.',
          style: small,
        ),
      ),
      for (var i = 0; i < _lines.length; i++)
        if (_lines[i].isText) _lineRow(i),
      TextButton.icon(
        onPressed: _lines.length >= _maxLines ? null : _addValue,
        icon: const Icon(Icons.add),
        label: const Text('Add a value'),
      ),
    ];
  }
}
