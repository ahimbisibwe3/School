part of 'timetable_templates.dart';

Timetable _classWeekTemplate() {
  final cells = <String, TimetableCell>{};
  void put(int r, int c, TimetableCell cell) =>
      cells[Timetable.key(r, c)] = cell;

  const days = ['Time', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];
  for (var c = 0; c < days.length; c++) {
    put(0, c, _header(days[c]));
  }
  const periods = [
    '8:00 – 9:00',
    '9:00 – 10:00',
    '10:00 – 10:30',
    '10:30 – 11:30',
    '11:30 – 12:30',
    '12:30 – 2:00',
    '2:00 – 3:00',
    '3:00 – 4:00',
  ];
  for (var r = 0; r < periods.length; r++) {
    put(r + 1, 0, _label(periods[r]));
  }
  for (var c = 1; c < days.length; c++) {
    put(3, c, _break(c == 3 ? 'Break' : ''));
    put(6, c, _break(c == 3 ? 'Lunch' : ''));
  }
  return Timetable(
    title: 'Class Timetable',
    type: TimetableType.classTimetable,
    rows: periods.length + 1,
    cols: days.length,
    colWidths: const [110, 130, 130, 130, 130, 130],
    cells: cells,
  );
}
