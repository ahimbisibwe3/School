part of 'semester_calendar_card.dart';

extension SemesterCalendarCardRow on SemesterCalendarCard {
  Widget _row(BuildContext context, CalendarDate field) {
    final value = calendar.valueOf(field);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(field.label),
      subtitle: Text(value ?? 'Not set'),
      trailing: OutlinedButton(
        onPressed: () => _pick(context, field),
        child: Text(value == null ? 'Set date' : 'Change'),
      ),
    );
  }

  String get _note {
    if (!calendar.nextIsSet) {
      return 'Enter the next semester dates from UHPAB. A daily reminder '
          'is sent while they are missing.';
    }
    return 'On ${calendar.nextStartsOn} every Active student moves up one '
        'semester. Held students stay where they are.';
  }
}
