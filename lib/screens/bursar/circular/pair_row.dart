import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../data/models/semester_end.dart';

/// Two fields side by side with a remove button: a fee line, an instalment,
/// a requirement or an item owed.
class PairRow extends StatelessWidget {
  final TextEditingController first;
  final TextEditingController second;
  final String firstLabel;
  final String secondLabel;
  final bool secondIsNumber;

  /// The second box holds a YYYY-MM-DD date: a button picks it from a
  /// calendar that opens at [dateStart] (the semester start) when empty.
  final bool secondIsDate;
  final DateTime? dateStart;
  final VoidCallback? onRemove;
  final ValueChanged<String>? onChanged;

  const PairRow({
    super.key,
    required this.first,
    required this.second,
    required this.firstLabel,
    required this.secondLabel,
    this.secondIsNumber = false,
    this.secondIsDate = false,
    this.dateStart,
    this.onRemove,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onRemove != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: first,
              enabled: enabled,
              decoration: InputDecoration(labelText: firstLabel),
              onChanged: onChanged,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextField(
              controller: second,
              enabled: enabled,
              keyboardType: secondIsNumber ? TextInputType.number : null,
              decoration: InputDecoration(
                labelText: secondLabel,
                suffixIcon: secondIsDate && enabled
                    ? IconButton(
                        tooltip: 'Pick a date',
                        icon: const AppIcon(AppIcons.spiralCalendar),
                        onPressed: () => _pickDate(context),
                      )
                    : null,
              ),
              onChanged: onChanged,
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final today = DateTime.now();
    final first = DateTime(today.year - 1);
    final last = DateTime(today.year + 3, 12, 31);
    var initial = SemesterEnd.parse(second.text.trim()) ?? dateStart ?? today;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null) return;
    second.text = SemesterEnd.format(picked);
    onChanged?.call(second.text);
  }
}
