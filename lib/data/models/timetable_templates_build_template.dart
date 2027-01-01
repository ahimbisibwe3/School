part of 'timetable_templates.dart';

Timetable buildTemplate(TimetableTemplate template) => switch (template) {
      TimetableTemplate.classWeek => _classWeekTemplate(),
      TimetableTemplate.exam => _examTemplate(),
      TimetableTemplate.semesterCalendar => _semesterCalendarTemplate(),
      TimetableTemplate.schoolCalendar => _schoolCalendarTemplate(),
      TimetableTemplate.blank => _blankTemplate(),
    };
