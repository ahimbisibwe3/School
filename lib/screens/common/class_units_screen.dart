import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/class_catalogue.dart';
import '../../data/models/subject.dart';
import '../../data/repositories/structure_repository.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';

/// One class and its units, to pick the one to work on. [onOpen] says what a
/// tap does.
class ClassUnitsScreen extends StatelessWidget {
  final String title;
  final ClassGroup group;
  final void Function(BuildContext context, Subject unit) onOpen;

  const ClassUnitsScreen({
    super.key,
    required this.title,
    required this.group,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: StreamBuilder<List<Subject>>(
        stream: StructureRepository().watchAllSubjects(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }
          final all = snapshot.data;
          if (all == null) return const AppLoadingIndicator();
          final units = [
            for (final s in all)
              if (s.programType == group.programType &&
                  s.year == group.year &&
                  s.semester == group.semester)
                s,
          ]..sort((a, b) => a.name.compareTo(b.name));
          return ListView(
            children: [
              ListTile(
                title: Text(group.title,
                    style: Theme.of(context).textTheme.titleMedium),
                subtitle: Text(
                  'Year ${group.year} Semester ${group.semester} · '
                  'Set ${setLabel(group.setNumber)} · '
                  '${group.studentCount} student${group.studentCount == 1 ? '' : 's'}',
                ),
              ),
              const Divider(height: 1),
              if (units.isEmpty)
                const AppEmptyState(
                  icon: Icons.menu_book_outlined,
                  title: 'No units for this class',
                  message: 'Add them in Academic Structure.',
                ),
              for (final unit in units)
                ListTile(
                  title: Text(unit.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onOpen(context, unit),
                ),
            ],
          );
        },
      ),
    );
  }
}
