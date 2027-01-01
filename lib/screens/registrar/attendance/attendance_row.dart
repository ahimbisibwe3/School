import 'package:material_ui/material_ui.dart';
import '../../../data/models/attendance.dart';

/// One student on the class list.
class AttendanceRow {
  final String admissionNumber;
  final String name;

  /// What is in the database, null if nothing has been recorded.
  Attendance? saved;

  final TextEditingController field;

  AttendanceRow(this.admissionNumber, this.name, this.saved)
      : field = TextEditingController(text: saved?.percentText ?? '');

  String? get error => Attendance.errorFor(field.text);

  double? get percent => error != null || field.text.trim().isEmpty
      ? null
      : double.parse(field.text.trim());

  bool get isChanged => error != null || percent != saved?.percent;
}
