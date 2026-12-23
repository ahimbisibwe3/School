import 'package:material_ui/material_ui.dart';

import '../../core/utils/class_catalogue.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/subject.dart';
import '../../data/repositories/structure_repository.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/content/subject_progress_card.dart';
import '../../widgets/staff/section_drawers.dart';
import '../common/class_list_screen.dart';

/// Read-only progress, class by class: the classes that exist now, in the
/// same format as Academic Structure, then the progress of that class's
/// subjects.
class TeachingProgressScreen extends StatelessWidget {
  const TeachingProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ClassListScreen(
      title: 'Teaching progress',
      drawer: appDrawer(context, current: 'progress'),
      onOpen: (context, group) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _ClassProgressScreen(group: group),
        ),
      ),
    );
  }
}

class _ClassProgressScreen extends StatefulWidget {
  final ClassGroup group;
  const _ClassProgressScreen({required this.group});

  @override
  State<_ClassProgressScreen> createState() => _ClassProgressScreenState();
}

class _ClassProgressScreenState extends State<_ClassProgressScreen> {
  late final Stream<List<Subject>> _subjects =
      StructureRepository().watchAllSubjects();

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    return Scaffold(
      appBar: AppBar(title: Text(group.title)),
      body: StreamBuilder<List<Subject>>(
        stream: _subjects,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }
          if (!snapshot.hasData) return const AppLoadingIndicator();
          final subjects = [
            for (final s in snapshot.data!)
              if (s.programType == group.programType &&
                  s.year == group.year &&
                  s.semester == group.semester)
                s,
          ]..sort((a, b) => a.name.compareTo(b.name));
          if (subjects.isEmpty) {
            return const AppEmptyState(
              icon: Icons.inbox_outlined,
              title: 'No subjects yet',
              message: 'Subjects added to this class will appear here.',
            );
          }
          // Built lazily, so only the subjects on screen are listened to.
          return ListView.builder(
            itemCount: subjects.length,
            itemBuilder: (context, i) {
              final s = subjects[i];
              return Column(
                key: ValueKey('${s.id}:${s.topics.join('|')}'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Text(
                      s.name,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  SubjectProgressCard(subject: s),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
