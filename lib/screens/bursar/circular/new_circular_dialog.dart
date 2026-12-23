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

typedef NewCircular = ({
  String id,
  CircularScope scope,
  String target,
  String title,
  String? copyFrom,
});

/// Asks who the circular is for (a class, a set or one student), then the
/// target and a title; offers to start from the latest circular. The id is
/// made from the date and time now, the scope and the target. Null if
/// cancelled.
Future<NewCircular?> showNewCircularDialog(
  BuildContext context, {
  String? latest,
}) async {
  // The sets the Registrar holds, offered as choices; a number can still be typed.
  final sets = await _registrarSets(context.read<EnrolledStudentsProvider>());
  final suggestedTitle = await _suggestedTitle();
  if (!context.mounted) return null;
  final title = TextEditingController(text: suggestedTitle);
  final setNumber = TextEditingController();
  StudentEntry? student;
  var scope = CircularScope.schoolClass;
  ProgramType? track;
  int? year;
  int? semester;
  var copy = latest != null;
  String? error;

  String? targetFor() {
    switch (scope) {
      case CircularScope.schoolClass:
        if (track == null || year == null || semester == null) return null;
        return CircularClass.keyFor(track!, year!, semester!);
      case CircularScope.classSet:
        final n = int.tryParse(setNumber.text.trim());
        return n == null || n < 1 ? null : '$n';
      case CircularScope.student:
        final code = student?.paymentNumber ?? '';
        return code.isEmpty ? null : code;
    }
  }

  return showDialog<NewCircular>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('New circular'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Who is it for?'),
              const SizedBox(height: 8),
              SegmentedButton<CircularScope>(
                showSelectedIcon: false,
                segments: [
                  for (final s in CircularScope.values)
                    ButtonSegment(value: s, label: Text(s.label)),
                ],
                selected: {scope},
                onSelectionChanged: (v) => setState(() {
                  scope = v.first;
                  error = null;
                }),
              ),
              const SizedBox(height: 12),
              if (scope == CircularScope.schoolClass)
                AcademicStructurePicker(
                  onChanged: (t, y, s) {
                    track = t;
                    year = y;
                    semester = s;
                  },
                ),
              if (scope == CircularScope.classSet) ...[
                if (sets.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final n in sets)
                        ChoiceChip(
                          label: Text('Set $n'),
                          selected: setNumber.text.trim() == '$n',
                          onSelected: (_) =>
                              setState(() => setNumber.text = '$n'),
                        ),
                    ],
                  ),
                TextField(
                  controller: setNumber,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Set number'),
                ),
              ],
              if (scope == CircularScope.student) ...[
                OutlinedButton.icon(
                  icon: const Icon(Icons.person_search),
                  label: Text(student?.name ?? 'Choose a student'),
                  onPressed: () async {
                    final picked = await Navigator.of(context).push<StudentEntry>(
                      MaterialPageRoute(
                        builder: (_) =>
                            const BursarStudentsScreen(pickMode: true),
                      ),
                    );
                    if (picked != null) setState(() => student = picked);
                  },
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'For a special case. It is shown to this student only.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              if (latest != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Start from the latest circular'),
                  subtitle: const Text('Wording and fees; not the dates.'),
                  value: copy,
                  onChanged: (v) => setState(() => copy = v),
                ),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final target = targetFor();
              if (target == null) {
                setState(() => error = switch (scope) {
                      CircularScope.schoolClass =>
                        'Choose the track, year and semester.',
                      CircularScope.classSet => 'Enter the set number.',
                      CircularScope.student => 'Choose a student.',
                    });
              } else if (title.text.trim().isEmpty) {
                setState(() => error = 'Give the circular a title.');
              } else {
                Navigator.pop(context, (
                  id: Circular.newId(scope, target, DateTime.now()),
                  scope: scope,
                  target: target,
                  title: title.text.trim(),
                  copyFrom: copy ? latest : null,
                ));
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    ),
  );
}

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
