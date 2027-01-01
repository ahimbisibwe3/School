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
