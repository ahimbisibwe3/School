import 'package:material_ui/material_ui.dart';
import 'timetable.dart';

part 'timetable_templates_timetable_template.dart';
part 'timetable_templates_build_template.dart';
part 'timetable_templates_calendars.dart';
part 'timetable_templates_class_week.dart';
part 'timetable_templates_plain.dart';

const int _headerBg = 0xFF1F4E5F; // brand teal
const int _white = 0xFFFFFFFF;
const int _labelBg = 0xFFE8EEF0;
const int _breakBg = 0xFFFFF3CD;

TimetableCell _header(String text) => TimetableCell(
      text: text,
      bg: _headerBg,
      fg: _white,
      bold: true,
      align: 1,
    );

TimetableCell _label(String text) =>
    TimetableCell(text: text, bg: _labelBg, bold: true);

TimetableCell _break(String text) =>
    TimetableCell(text: text, bg: _breakBg, italic: true, align: 1);

