part of 'timetable_templates.dart';

Timetable _semesterCalendarTemplate() {
  final cells = <String, TimetableCell>{};
  void put(int r, int c, TimetableCell cell) =>
      cells[Timetable.key(r, c)] = cell;

  const heads = ['Week', 'Dates', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Notes'];
  for (var c = 0; c < heads.length; c++) {
    put(0, c, _header(heads[c]));
  }
  for (var w = 1; w <= 16; w++) {
    put(w, 0, _label('Week $w'));
  }
  return Timetable(
    title: 'Semester Calendar',
    type: TimetableType.semesterCalendar,
    rows: 17,
    cols: heads.length,
    colWidths: const [80, 140, 100, 100, 100, 100, 100, 220],
    cells: cells,
  );
}

Timetable _schoolCalendarTemplate() {
  final cells = <String, TimetableCell>{};
  void put(int r, int c, TimetableCell cell) =>
      cells[Timetable.key(r, c)] = cell;

  const heads = ['Term / Semester', 'Starts', 'Ends', 'Key dates', 'Notes'];
  for (var c = 0; c < heads.length; c++) {
    put(0, c, _header(heads[c]));
  }
  const labels = [
    'Semester 1',
    'Mid-semester break',
    'Semester 2',
    'Examinations',
    'Holidays',
    'Graduation',
  ];
  for (var r = 0; r < labels.length; r++) {
    put(r + 1, 0, _label(labels[r]));
  }
  return Timetable(
    title: 'School Calendar',
    type: TimetableType.calendar,
    rows: labels.length + 1,
    cols: heads.length,
    colWidths: const [160, 110, 110, 240, 200],
    cells: cells,
  );
}
