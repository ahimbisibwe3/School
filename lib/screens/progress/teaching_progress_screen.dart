import 'package:material_ui/material_ui.dart';

import '../../core/constants/academic_structure.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/subject.dart';
import '../../data/repositories/structure_repository.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/content/subject_progress_card.dart';
import '../../widgets/staff/section_drawers.dart';

/// Read-only progress by track.
class TeachingProgressScreen extends StatefulWidget {
  const TeachingProgressScreen({super.key});

  @override
  State<TeachingProgressScreen> createState() => _TeachingProgressScreenState();
}

class _TeachingProgressScreenState extends State<TeachingProgressScreen> {
  final _repository = StructureRepository();
  late final Stream<List<Subject>> _subjects = _repository.watchAllSubjects();
  ProgramType _track = ProgramType.values.first;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Teaching progress')),
      drawer: appDrawer(context, current: 'progress'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: DropdownButton<ProgramType>(
              isExpanded: true,
              value: _track,
              items: [
                for (final type in ProgramType.values)
                  DropdownMenuItem(
                    value: type,
                    child: Text(kTrackDefinitions[type]?.label ?? type.name),
                  ),
              ],
              onChanged: (t) => setState(() => _track = t ?? _track),
            ),
          ),
          Expanded(child: _list()),
        ],
      ),
    );
  }

  Widget _list() {
    return StreamBuilder<List<Subject>>(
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
            if (s.programType == _track) s,
        ]..sort((a, b) {
            if (a.year != b.year) return a.year - b.year;
            if (a.semester != b.semester) return a.semester - b.semester;
            return a.name.compareTo(b.name);
          });
        if (subjects.isEmpty) {
          return const AppEmptyState(
            icon: Icons.inbox_outlined,
            title: 'No subjects yet',
            message: 'Subjects added to this track will appear here.',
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
                    '${s.name} · Year ${s.year}, Semester ${s.semester}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                SubjectProgressCard(subject: s),
              ],
            );
          },
        );
      },
    );
  }
}
