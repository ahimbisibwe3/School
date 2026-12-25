import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../data/models/circular_class.dart';
import '../../../data/models/circular_dates.dart';
import '../../../data/models/circular_semester_dates.dart';
import '../../../data/models/semester_end.dart';
import '../../../data/repositories/semester_calendar_repository.dart';
import '../../../data/repositories/circular_repository.dart';
import '../../bursar/circular/circular_action.dart';

/// The reporting date, time and note of one class.
class ClassDatesCard extends StatefulWidget {
  final String semester;
  final CircularClass block;
  final CircularDates? saved;
  final CircularRepository repository;

  const ClassDatesCard({
    super.key,
    required this.semester,
    required this.block,
    required this.saved,
    required this.repository,
  });

  @override
  State<ClassDatesCard> createState() => _ClassDatesCardState();
}

class _ClassDatesCardState extends State<ClassDatesCard> {
  late String _date = widget.saved?.reportingDate ?? '';
  late String _time = widget.saved?.reportingTime ?? '';
  late final _note = TextEditingController(text: widget.saved?.note ?? '');
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (_date.isEmpty) _suggestDate();
  }

  /// A class with no reporting date yet starts at the next semester start on
  /// the calendar. It is saved only when the Registrar saves, and can be changed.
  Future<void> _suggestDate() async {
    try {
      final calendar = await SemesterCalendarRepository()
          .watch()
          .first
          .timeout(const Duration(seconds: 4));
      final start = upcomingSemesterStart(calendar, DateTime.now());
      if (start != null && mounted && _date.isEmpty) {
        setState(() => _date = SemesterEnd.format(start));
      }
    } catch (_) {
      // No calendar yet: the date is chosen by hand.
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 1);
    final last = DateTime(now.year + 5);
    var initial = DateTime.tryParse(_date) ?? now;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (day != null) {
      setState(() => _date = '${day.year}-${_two(day.month)}-${_two(day.day)}');
    }
  }

  Future<void> _pickTime() async {
    final parts = _time.split(':');
    final time = await showTimePicker(
      context: context,
      initialTime: parts.length == 2
          ? TimeOfDay(
              hour: int.tryParse(parts[0]) ?? 17,
              minute: int.tryParse(parts[1]) ?? 0,
            )
          : const TimeOfDay(hour: 17, minute: 0),
    );
    if (time != null) {
      setState(() => _time = '${_two(time.hour)}:${_two(time.minute)}');
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final saved = await circularAction(
      context,
      () => widget.repository.saveDates(
        widget.semester,
        widget.block.classKey,
        CircularDates(
          reportingDate: _date,
          reportingTime: _time,
          note: _note.text,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    // Saved, or sent to the Registrar for approval: leave, as other forms do.
    if (saved) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.block.label,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _pickDate,
                    icon: const AppIcon(AppIcons.spiralCalendar),
                    label: Text(_date.isEmpty ? 'Choose the date' : _date),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _pickTime,
                    icon: const AppIcon(AppIcons.alarmClock),
                    label: Text(
                      _time.isEmpty ? 'Before what time?' : 'Before $_time',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'two weeks psychiatric experience at Butabika',
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: _busy ? null : _save,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
