import 'package:material_ui/material_ui.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../../data/repositories/structure_repository.dart';
import 'assigned_subject_tile.dart';

/// The tutor's assigned subjects. All of them load in one batch, and again
/// only when the set of assigned subjects changes.
class AssignedSubjectList extends StatefulWidget {
  final List<TutorAssignment> assignments;
  final StructureRepository structureRepository;

  const AssignedSubjectList({
    super.key,
    required this.assignments,
    required this.structureRepository,
  });

  @override
  State<AssignedSubjectList> createState() => _AssignedSubjectListState();
}

class _AssignedSubjectListState extends State<AssignedSubjectList> {
  late Future<Map<String, Subject>> _subjects;
  late String _key;

  static String _keyOf(List<TutorAssignment> list) =>
      (list.map((a) => a.subjectId).toList()..sort()).join(',');

  void _load() {
    _key = _keyOf(widget.assignments);
    _subjects = widget.structureRepository.getSubjectsByIds(
      widget.assignments.map((a) => a.subjectId),
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(AssignedSubjectList old) {
    super.didUpdateWidget(old);
    // Topic changes rebuild the rows; the subjects are not read again.
    if (_keyOf(widget.assignments) != _key) _load();
  }

  @override
  Widget build(BuildContext context) {
    final assignments = widget.assignments;
    return FutureBuilder<Map<String, Subject>>(
      future: _subjects,
      builder: (context, snapshot) {
        final loaded = snapshot.data;
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: assignments.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final a = assignments[index];
            return AssignedSubjectTile(
              assignment: a,
              subject: loaded?[a.subjectId],
              // An error is treated as "not loaded yet" until the next try.
              loading: loaded == null && !snapshot.hasError,
            );
          },
        );
      },
    );
  }
}
