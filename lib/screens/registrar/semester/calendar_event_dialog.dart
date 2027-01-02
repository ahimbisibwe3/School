part of 'calendar_events_card.dart';

/// Asks for one exam, activity or holiday; pops the [CalendarEvent] made.
class _CalendarEventDialog extends StatefulWidget {
  const _CalendarEventDialog();

  @override
  State<_CalendarEventDialog> createState() => _CalendarEventDialogState();
}

class _CalendarEventDialogState extends State<_CalendarEventDialog> {
  final _title = TextEditingController();
  var _kind = CalendarEventKind.exam;
  var _audience = TimetableAudience.students;
  DateTime? _date;
  DateTime? _endDate;
  int? _start;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDay(DateTime? initial) {
    final today = DateUtils.dateOnly(DateTime.now());
    return showDatePicker(
      context: context,
      initialDate: initial ?? today,
      firstDate: today,
      lastDate: DateTime(today.year + 2, today.month, today.day),
    );
  }

  Future<void> _pickStart() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (_start ?? 480) ~/ 60, minute: 0),
    );
    if (time != null) setState(() => _start = time.hour * 60 + time.minute);
  }

  void _save() {
    final title = _title.text.trim();
    final date = _date;
    if (title.length < 2) {
      setState(() => _error = 'Give it a name.');
      return;
    }
    if (date == null) {
      setState(() => _error = 'Choose the date.');
      return;
    }
    final end = _endDate ?? date;
    if (end.isBefore(date)) {
      setState(() => _error = 'It cannot end before it starts.');
      return;
    }
    Navigator.of(context).pop(
      CalendarEvent(
        id: '',
        kind: _kind,
        title: title.length > 120 ? title.substring(0, 120) : title,
        date: date,
        endDate: end,
        // A holiday lasts the day; a time only makes sense for the others.
        start: _kind == CalendarEventKind.holiday ? null : _start,
        audience: _audience,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final day = DateFormat('EEE d MMM yyyy');
    final timed = _kind != CalendarEventKind.holiday;
    return AlertDialog(
      title: const Text('Add to the calendar'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<CalendarEventKind>(
              initialValue: _kind,
              decoration: const InputDecoration(labelText: 'Kind'),
              items: [
                for (final k in CalendarEventKind.values)
                  DropdownMenuItem(value: k, child: Text(k.label)),
              ],
              onChanged: (v) => setState(() => _kind = v ?? _kind),
            ),
            TextField(
              controller: _title,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Name',
                hintText: 'e.g. Anatomy paper 1',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date'),
              subtitle: Text(_date == null ? 'Not chosen' : day.format(_date!)),
              onTap: () async {
                final d = await _pickDay(_date);
                if (d != null) setState(() => _date = d);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Last day (if more than one)'),
              subtitle: Text(
                _endDate == null ? 'Same day' : day.format(_endDate!),
              ),
              trailing: _endDate == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _endDate = null),
                    ),
              onTap: () async {
                final d = await _pickDay(_endDate ?? _date);
                if (d != null) setState(() => _endDate = d);
              },
            ),
            if (timed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Starts at (optional)'),
                subtitle: Text(
                  _start == null
                      ? 'All day, announced at 7 in the morning'
                      : '${(_start! ~/ 60).toString().padLeft(2, '0')}:'
                          '${(_start! % 60).toString().padLeft(2, '0')}',
                ),
                trailing: _start == null
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _start = null),
                      ),
                onTap: _pickStart,
              ),
            DropdownButtonFormField<TimetableAudience>(
              initialValue: _audience,
              decoration: const InputDecoration(labelText: 'Who it is for'),
              items: [
                for (final a in TimetableAudience.values)
                  DropdownMenuItem(value: a, child: Text(a.label)),
              ],
              onChanged: (v) => setState(() => _audience = v ?? _audience),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Add')),
      ],
    );
  }
}
