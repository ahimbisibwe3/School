import 'package:material_ui/material_ui.dart';

import '../../../../data/models/placement.dart';
import '../../../../data/models/semester_calendar.dart';
import '../../../../data/repositories/semester_calendar_repository.dart';
import '../../../../widgets/forms/date_field.dart';

/// The placement to give every marked student: where, when, what to do and
/// what to gain. The dates must lie inside one semester, as for one student;
/// the Worker checks them again for each student.
class BulkPlacementDialog extends StatefulWidget {
  final int count;

  const BulkPlacementDialog({super.key, required this.count});

  @override
  State<BulkPlacementDialog> createState() => _BulkPlacementDialogState();
}

class _BulkPlacementDialogState extends State<BulkPlacementDialog> {
  final _form = GlobalKey<FormState>();
  final _hospital = TextEditingController();
  final _activities = TextEditingController();
  final _experience = TextEditingController();
  final _start = TextEditingController();
  final _end = TextEditingController();
  SemesterCalendar? _calendar;
  String? _error;

  @override
  void initState() {
    super.initState();
    SemesterCalendarRepository().watch().first.then((c) {
      if (mounted) setState(() => _calendar = c);
    }).catchError((_) {
      // The Worker makes the same check.
    });
  }

  @override
  void dispose() {
    for (final c in [_hospital, _activities, _experience, _start, _end]) {
      c.dispose();
    }
    super.dispose();
  }

  void _send() {
    if (!_form.currentState!.validate()) return;
    final dates = Placement.dateError(_start.text, _end.text);
    final calendar = _calendar;
    final window = dates == null && calendar != null
        ? Placement.windowProblem(_start.text, _end.text, calendar)
        : null;
    if (dates != null || window != null) {
      setState(() => _error = dates ?? window);
      return;
    }
    Navigator.pop<Map<String, Object>>(context, {
      'hospital': _hospital.text.trim(),
      'activities': _activities.text.trim(),
      'experience': _experience.text.trim(),
      'startDate': _start.text,
      'endDate': _end.text,
    });
  }

  Widget _text(TextEditingController c, String label, String missing) =>
      TextFormField(
        controller: c,
        decoration: InputDecoration(labelText: label),
        textCapitalization: TextCapitalization.sentences,
        maxLength: Placement.maxText,
        minLines: 3,
        maxLines: 8,
        validator: (v) => (v ?? '').trim().isEmpty ? missing : null,
      );

  Widget _date(TextEditingController c, String label, {bool isEnd = false}) {
    final now = DateTime.now();
    final windows =
        _calendar == null ? <PlacementWindow>[] : Placement.windowsOf(_calendar!);
    return DateField(
      controller: c,
      label: label,
      initialDate: now,
      firstDate: windows.isEmpty
          ? DateTime(now.year - 5)
          : DateTime.parse(windows.first.start),
      lastDate: windows.isEmpty
          ? DateTime(now.year + 5, 12, 31)
          : DateTime.parse(windows.last.end),
      // The end cannot be chosen before the start.
      notBefore: isEnd ? () => DateTime.tryParse(_start.text) : null,
      checker: isEnd ? (v) => Placement.dateError(_start.text, v) : null,
      onPicked: () => setState(() {
        if (!isEnd && Placement.dateError(_start.text, _end.text) != null) {
          _end.clear();
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final calendar = _calendar;
    final windows = calendar == null ? <PlacementWindow>[] : Placement.windowsOf(calendar);
    return AlertDialog(
      title: Text('Place ${widget.count} student${widget.count == 1 ? '' : 's'}'),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _hospital,
              decoration: const InputDecoration(labelText: 'Hospital'),
              textCapitalization: TextCapitalization.words,
              maxLength: Placement.maxHospital,
              validator: (v) => (v ?? '').trim().isEmpty ? 'Enter the hospital' : null,
            ),
            _date(_start, 'Start date'),
            const SizedBox(height: 12),
            _date(_end, 'End date', isEnd: true),
            const SizedBox(height: 12),
            _text(_activities, 'Activities to perform', 'Enter the activities'),
            _text(_experience, 'Experience to gain', 'Enter the experience to gain'),
            if (calendar != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  windows.isEmpty
                      ? 'The semester dates are not set. Set them in the Semester calendar first.'
                      : 'A placement must lie inside one semester: '
                          '${windows.map((w) => '${w.name} ${w.start} to ${w.end}').join(', ')}.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _send, child: const Text('Place')),
      ],
    );
  }
}
