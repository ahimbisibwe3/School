import 'package:material_ui/material_ui.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../widgets/common/class_history_button.dart';
import '../../../widgets/forms/academic_structure_picker.dart';

/// The Principal and Deputy pick a class and see what changed in its fees and
/// requirements. Read only.
class ClassHistoryScreen extends StatefulWidget {
  const ClassHistoryScreen({super.key});

  @override
  State<ClassHistoryScreen> createState() => _ClassHistoryScreenState();
}

class _ClassHistoryScreenState extends State<ClassHistoryScreen> {
  ProgramType? _track;
  int? _year;
  int? _semester;

  @override
  Widget build(BuildContext context) {
    final track = _track, year = _year, semester = _semester;
    return Scaffold(
      appBar: AppBar(title: const Text('Class fee history')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AcademicStructurePicker(
            onChanged: (t, y, s) => setState(() {
              _track = t;
              _year = y;
              _semester = s;
            }),
          ),
          const SizedBox(height: 16),
          if (track != null && year != null && semester != null)
            ClassHistoryButton(
              load: () =>
                  FeeRepository().classSetupHistory(track, year, semester),
            ),
        ],
      ),
    );
  }
}
