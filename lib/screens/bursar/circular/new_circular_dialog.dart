import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../data/models/circular.dart';
import '../../../data/models/circular_class.dart';
import '../../../data/models/student_entry.dart';
import '../../../data/models/circular_semester_dates.dart';
import '../../../data/repositories/semester_calendar_repository.dart';
import '../../../providers/enrolled_students_provider.dart';
import '../directory/bursar_students_screen.dart';
import '../../../widgets/forms/academic_structure_picker.dart';

part 'new_circular_dialog_show_new_circular_dialog.dart';

typedef NewCircular = ({
  String id,
  CircularScope scope,
  String target,
  String title,
  String? copyFrom,
});

/// Whole-numbered sets of students still on the Registrar's books, lowest
/// first. A circular for a set is keyed by a whole number. Empty when they
/// cannot be read now.
Future<List<int>> _registrarSets(EnrolledStudentsProvider enrolled) async {
  try {
    final students = await enrolled.watch().first;
    final sets = <int>{
      for (final s in students)
        if (s.movedTo == null && s.status.isEnrolled && s.setNumber != null &&
            s.setNumber == s.setNumber!.truncate())
          s.setNumber!.truncate(),
    }.toList()
      ..sort();
    return sets;
  } catch (_) {
    return const [];
  }
}

/// "Fees circular 2026/27", from the Registrar's calendar: the academic year
/// of the semester this circular is for. Empty when there is no calendar.
Future<String> _suggestedTitle() async {
  try {
    final calendar = await SemesterCalendarRepository()
        .watch()
        .first
        .timeout(const Duration(seconds: 3));
    final dates = circularSemesterDates(calendar, DateTime.now());
    return dates == null ? '' : 'Fees circular ${academicYearFor(dates.start)}';
  } catch (_) {
    return '';
  }
}
