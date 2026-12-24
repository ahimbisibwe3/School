import 'package:material_ui/material_ui.dart';

import '../../common/class_list_screen.dart';
import '../../common/class_units_screen.dart';
import 'coursework_screen.dart';
import 'coursework_settings_screen.dart';

/// Coursework starts from the classes that exist, then the unit, then the
/// students, as Attendance does. Replaces the Program, Year and Semester
/// pickers.
class CourseworkClassesScreen extends StatelessWidget {
  const CourseworkClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ClassListScreen(
      title: 'Coursework',
      actions: [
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
