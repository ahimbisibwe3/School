import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/circular_class.dart';
import '../../../data/models/circular_class_suggestion.dart';
import '../../../data/models/circular_plan.dart';
import '../../../data/models/circular_semester_dates.dart';
import '../../../data/models/fee_line.dart';
import '../../../data/repositories/circular_repository.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/repositories/semester_calendar_repository.dart';
import '../../../providers/enrolled_students_provider.dart';

/// What a set circular's prefill did: the blocks made and the classes of the
/// set that still need a block by hand (no saved tuition for them).
typedef SetPrefill = ({int made, List<String> byHand});

/// Gives a new set circular a block for each class the set has students in,
/// with the saved class tuition as its one fee line and "Clear the rest by"
/// at the end of the semester. The Bursar still edits each block. A class
/// with no saved tuition is left for him to add. Never throws: a set that
/// cannot be read just gets no blocks.
Future<SetPrefill> prefillSetCircular(
  BuildContext context,
  String semester,
  int setNumber,
) async {
  final enrolled = context.read<EnrolledStudentsProvider>();
  final repository = CircularRepository();
  final fees = FeeRepository();
  var made = 0;
  final byHand = <String>[];
  try {
    final students =
        await enrolled.watch().first.timeout(const Duration(seconds: 6));
    String clearBy = '';
    try {
      final calendar = await SemesterCalendarRepository()
          .watch()
          .first
          .timeout(const Duration(seconds: 4));
      final dates = circularSemesterDates(calendar, DateTime.now());
      if (dates != null) clearBy = circularDay(dates.end);
    } catch (_) {
      // No calendar: the date stays blank for the Bursar to fill.
    }
    for (final c in classesOfSet(students, setNumber)) {
      final label = CircularClass.defaultLabel(c.type, c.year, c.semester);
      final tuition = await fees.savedClassTuition(c.type, c.year, c.semester);
      if (tuition == null || tuition <= 0) {
        byHand.add(label);
        continue;
      }
      try {
        await repository.saveClass(
          semester,
          CircularClass(
            programType: c.type,
            year: c.year,
            semester: c.semester,
            label: label,
            lines: [FeeLine(name: 'Tuition', amount: tuition)],
            plan: CircularPlan(startMinimum: 0, clearBy: clearBy),
          ),
        );
        made++;
      } on SentForApproval {
        made++; // Queued for the senior; it arrives once approved.
      } on AppFailure {
        byHand.add(label);
      }
    }
  } catch (_) {
    // Left for the Bursar to add by hand.
  }
  return (made: made, byHand: byHand);
}
