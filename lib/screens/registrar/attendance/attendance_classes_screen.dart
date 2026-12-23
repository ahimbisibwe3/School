import 'package:material_ui/material_ui.dart';

import '../../common/class_list_screen.dart';
import '../../common/class_units_screen.dart';
import 'attendance_screen.dart';

/// Attendance starts from the classes that exist, then the unit, then the
/// students. Replaces the Program, Year and Semester pickers.
class AttendanceClassesScreen extends StatelessWidget {
  const AttendanceClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ClassListScreen(
      title: 'Attendance',
      onOpen: (context, group) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ClassUnitsScreen(
            title: 'Attendance',
            group: group,
            onOpen: (context, unit) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AttendanceScreen(unit: unit, setNumber: group.setNumber),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
