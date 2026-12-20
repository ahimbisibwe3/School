part of 'timetable_templates.dart';

Timetable _examTemplate() {
  final cells = <String, TimetableCell>{};
  void put(int r, int c, TimetableCell cell) =>
      cells[Timetable.key(r, c)] = cell;

  const heads = [
    'Date',
    'Day',
    'Time',
    'Course / Subject',
    'Venue',
    'Invigilator',
  ];
  for (var c = 0; c < heads.length; c++) {
    put(0, c, _header(heads[c]));
  }
  return Timetable(
    title: 'Examination Timetable',
    type: TimetableType.exam,
    rows: 11,
    cols: heads.length,
    colWidths: const [100, 90, 110, 200, 130, 150],
    cells: cells,
    footnotes: const ['Candidates must arrive 30 minutes before the paper.'],
  );
}

Timetable _blankTemplate() {
  final cells = <String, TimetableCell>{};
  void put(int r, int c, TimetableCell cell) =>
      cells[Timetable.key(r, c)] = cell;

  for (var c = 0; c < 5; c++) {
    put(0, c, _header(''));
  }
  return Timetable(
    title: 'Untitled',
    type: TimetableType.custom,
    rows: 8,
    cols: 5,
    colWidths: List<int>.filled(5, Timetable.defaultColWidth),
    cells: cells,
  );
}
