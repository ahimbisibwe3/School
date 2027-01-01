import 'package:material_ui/material_ui.dart';

/// [value] is stored; must match the rules.
enum TimetableType {
  classTimetable('class', 'Class timetable', Icons.schedule),
  exam('exam', 'Exam timetable', Icons.assignment),
  calendar('calendar', 'School calendar', Icons.calendar_month),
  semesterCalendar('semester_calendar', 'Semester calendar', Icons.date_range),
  custom('custom', 'Other', Icons.grid_on);

  final String value;
  final String label;
  final IconData icon;
  const TimetableType(this.value, this.label, this.icon);

  static TimetableType fromValue(String? value) => TimetableType.values
      .firstWhere((t) => t.value == value, orElse: () => TimetableType.custom);
}

/// Listing only; published ones are readable by anyone.
enum TimetableAudience {
  everyone('everyone', 'Everyone (public)'),
  students('students', 'Students'),
  staff('staff', 'Staff and tutors');

  final String value;
  final String label;
  const TimetableAudience(this.value, this.label);

  static TimetableAudience fromValue(String? value) =>
      TimetableAudience.values.firstWhere(
        (a) => a.value == value,
        orElse: () => TimetableAudience.staff,
      );
}

enum TimetableStatus { draft, published }
