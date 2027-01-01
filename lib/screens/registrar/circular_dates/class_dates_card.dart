import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../data/models/circular_class.dart';
import '../../../data/models/circular_dates.dart';
import '../../../data/models/circular_semester_dates.dart';
import '../../../data/models/semester_end.dart';
import '../../../data/repositories/semester_calendar_repository.dart';
import '../../../data/repositories/circular_repository.dart';
import '../../bursar/circular/circular_action.dart';

part 'class_dates_card_class_dates_card.dart';

part 'class_dates_card_suggest_date.dart';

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

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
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
