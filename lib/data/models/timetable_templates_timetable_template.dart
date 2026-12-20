part of 'timetable_templates.dart';

/// Editable starting templates.
enum TimetableTemplate {
  classWeek(
    'Class timetable',
    'Days across, periods down, with break and lunch rows',
    Icons.schedule,
  ),
  exam(
    'Exam timetable',
    'Date, day, time, subject, venue and invigilator',
    Icons.assignment,
  ),
  semesterCalendar(
    'Semester calendar',
    'Week by week, Monday to Friday, with a notes column',
    Icons.date_range,
  ),
  schoolCalendar(
    'School calendar',
    'Terms and semesters with start and end dates, key dates and notes',
    Icons.calendar_month,
  ),
  blank(
    'Blank grid',
    'A plain grid to design from scratch',
    Icons.grid_on,
  );

  final String label;
  final String description;
  final IconData icon;
  const TimetableTemplate(this.label, this.description, this.icon);
}
