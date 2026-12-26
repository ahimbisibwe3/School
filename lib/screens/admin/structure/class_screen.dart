import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/class_catalogue.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_account.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../core/utils/staff_access.dart';
import 'add_subject_dialog.dart';
import 'class_standard_units.dart';
import 'class_subject_actions.dart';
import 'class_subject_tile.dart';

/// One class: who it is, and its subjects with their topics and tutors,
/// grouped under Year and Semester headings (its own semester open first).
class ClassScreen extends StatefulWidget {
  final ClassGroup group;
  const ClassScreen({super.key, required this.group});

  @override
  State<ClassScreen> createState() => _ClassScreenState();
}

class _ClassScreenState extends State<ClassScreen> {
  late final _subjects =
      StructureRepository().watchSubjectsForTrack(widget.group.programType);
  late final _assignments =
      TutorRepository().watchAllAssignments().asBroadcastStream();
  late final _tutors = TutorRepository().watchAllTutors().asBroadcastStream();

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    return Scaffold(
      appBar: AppBar(title: Text('${g.course} · Set ${setLabel(g.setNumber)}')),
      body: StreamBuilder<List<Subject>>(
        stream: _subjects,
        builder: (context, subjectSnap) =>
            StreamBuilder<List<TutorAssignment>>(
          stream: _assignments,
          builder: (context, assignmentSnap) =>
              StreamBuilder<List<TutorAccount>>(
            stream: _tutors,
            builder: (context, tutorSnap) {
              final error =
                  subjectSnap.error ?? assignmentSnap.error ?? tutorSnap.error;
              if (error != null) {
                return AppErrorDisplay(
                  failure: UnknownFailure(error.toString()),
                );
              }
              final subjects = subjectSnap.data;
              final assignments = assignmentSnap.data;
              final tutors = tutorSnap.data;
              if (subjects == null || assignments == null || tutors == null) {
                return const AppLoadingIndicator();
              }
              return _body(subjects, assignments, tutors);
            },
          ),
        ),
      ),
    );
  }

  Widget _body(
    List<Subject> subjects,
    List<TutorAssignment> assignments,
    List<TutorAccount> tutors,
  ) {
    final g = widget.group;
    final names = {for (final t in tutors) t.id: t.name};
    final canAssign = StaffAccess.of(context).canAssignTutors;
    final canEdit = StaffAccess.of(context).canEditStructure;
    final isRegistrar = StaffAccess.of(context).isRegistrar;
    final places = {
      (year: g.year, semester: g.semester),
      for (final s in subjects) (year: s.year, semester: s.semester),
    }.toList()
      ..sort((a, b) => a.year != b.year
          ? a.year - b.year
          : a.semester - b.semester);

    return ListView(
      children: [
        ListTile(
          title: Text(g.setTitle),
          subtitle: Text(
            '${g.studentCount} student${g.studentCount == 1 ? '' : 's'} · '
            '${g.course}',
          ),
        ),
        const Divider(height: 1),
        for (final place in places) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'Year ${place.year} · Semester ${place.semester}'
              '${place.year == g.year && place.semester == g.semester ? ' (this class)' : ''}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          for (final s in ([
            for (final s in subjects)
              if (s.year == place.year && s.semester == place.semester) s,
          ]..sort((a, b) => a.name.compareTo(b.name))))
            _subjectTile(
                s, subjects, assignments, tutors, names, canAssign, canEdit,
                isRegistrar),
          if (canEdit) ...[
            ClassStandardUnits(
              key: ValueKey('units-${place.year}-${place.semester}'),
              track: g.programType,
              year: place.year,
              semester: place.semester,
              subjects: subjects,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add subject'),
                  onPressed: () => _addSubject(place.year, place.semester),
                ),
              ),
            ),
          ],
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _subjectTile(
    Subject s,
    List<Subject> subjects,
    List<TutorAssignment> assignments,
    List<TutorAccount> tutors,
    Map<String, String> names,
    bool canAssign,
    bool canEdit,
    bool isRegistrar,
  ) {
    final mine = [
      for (final a in assignments)
        if (a.subjectId == s.id) a,
    ];
    final act = canAssign || canEdit
        ? SubjectActions(
            context: context,
            subject: s,
            assignments: mine,
            tutors: tutors,
            allSubjects: subjects,
          )
        : null;
    return ClassSubjectTile(
      key: ValueKey(s.id),
      subject: s,
      assignments: mine,
      tutorNames: names,
      onAssignTopics: canAssign ? act?.pickTutorForTopics : null,
      menu: act == null || !canEdit
          ? null
          : PopupMenuButton<String>(
              tooltip: 'Subject',
              onSelected: (v) =>
                  v == 'rename' ? act.renameSubject() : act.deleteSubject(),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'rename', child: Text('Rename')),
                if (isRegistrar)
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
      topicTrailingFor: act == null || !canEdit
          ? null
          : (topic) => PopupMenuButton<String>(
                tooltip: 'Topic',
                onSelected: (v) => v == 'rename'
                    ? act.renameTopic(topic)
                    : act.removeTopic(topic),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(value: 'remove', child: Text('Remove')),
                ],
              ),
      trailingFor: act == null || !canAssign
          ? null
          : (a) => PopupMenuButton<String>(
                tooltip: 'Tutor',
                onSelected: (v) => switch (v) {
                  'topics' => act.assignTopics(a),
                  'replace' => act.replaceTutor(a),
                  _ => act.removeTutor(a),
                },
                itemBuilder: (_) => [
                  if (s.topics.isNotEmpty)
                    const PopupMenuItem(
                      value: 'topics',
                      child: Text('Change topics'),
                    ),
                  const PopupMenuItem(
                    value: 'replace',
                    child: Text('Replace tutor'),
                  ),
                  const PopupMenuItem(value: 'remove', child: Text('Remove')),
                ],
              ),
      actions: act == null
          ? const []
          : [
              Wrap(
                spacing: 8,
                children: [
                  if (canEdit)
                    TextButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Add topic'),
                      onPressed: act.addTopic,
                    ),
                  if (canAssign)
                    TextButton.icon(
                      icon: const AppIcon(AppIcons.teacherAdd),
                      label: const Text('Assign tutor'),
                      onPressed: act.assignTutor,
                    ),
                  if (canAssign && act.previousStage != null)
                    TextButton.icon(
                      icon: const Icon(Icons.content_copy),
                      label: Text(
                        'Same tutors as ${act.previousStage!.name}',
                      ),
                      onPressed: act.copyFromPrevious,
                    ),
                ],
              ),
            ],
    );
  }

  Future<void> _addSubject(int year, int semester) async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => AddSubjectDialog(
        repository: StructureRepository(),
        track: widget.group.programType,
        year: year,
        semester: semester,
      ),
    );
    if (added == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Subject added.')));
    }
  }
}
