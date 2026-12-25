import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/coursework_settings_repository.dart';
import '../../../data/repositories/coursework_sheet_repository.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../providers/enrolled_students_provider.dart';

import '../../common/class_list_screen.dart';
import '../../common/class_units_screen.dart';
import 'coursework_screen.dart';
import 'coursework_settings_screen.dart';
import 'coursework_status_screen.dart';

/// Coursework starts from the classes that exist, then the unit, then the
/// students, as Attendance does. Replaces the Program, Year and Semester
/// pickers.
class CourseworkClassesScreen extends StatefulWidget {
  const CourseworkClassesScreen({super.key});

  @override
  State<CourseworkClassesScreen> createState() =>
      _CourseworkClassesScreenState();
}

class _CourseworkClassesScreenState extends State<CourseworkClassesScreen> {
  @override
  void initState() {
    super.initState();
    _syncSheets();
  }

  /// Keeps each tutor's marking sheets in step with the students, the
  /// subjects and the settings, so a tutor's class list fills itself. A
  /// failure (an assistant whose changes wait for approval, no network) is
  /// not shown: the next visit tries again.
  Future<void> _syncSheets() async {
    try {
      final students =
          await context.read<EnrolledStudentsProvider>().watch().first;
      final subjects = await StructureRepository().watchAllSubjects().first;
      final assignments = await TutorRepository().watchAllAssignments().first;
      final settings = await CourseworkSettingsRepository().load();
      await CourseworkSheetRepository().syncSheets(
        students: students,
        subjects: subjects,
        settings: settings,
        subjectsWithTutor: {for (final a in assignments) a.subjectId},
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return ClassListScreen(
      title: 'Coursework',
      actions: [
        IconButton(
          tooltip: 'Marks from tutors',
          icon: const AppIcon(AppIcons.checkBoxWithCheck),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const CourseworkStatusScreen(),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Pass mark, grades and parts',
          icon: const Icon(Icons.tune),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const CourseworkSettingsScreen(),
            ),
          ),
        ),
      ],
      onOpen: (context, group) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ClassUnitsScreen(
            title: 'Coursework',
            group: group,
            onOpen: (context, unit) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    CourseworkScreen(subject: unit, setNumber: group.setNumber),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
