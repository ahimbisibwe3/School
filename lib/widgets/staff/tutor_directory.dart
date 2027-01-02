import 'package:material_ui/material_ui.dart';

import '../../core/utils/tutor_grouping.dart';
import '../../data/models/subject.dart';
import '../../data/models/tutor_account.dart';
import '../../data/models/tutor_assignment.dart';
import '../../data/repositories/structure_repository.dart';
import '../../data/repositories/tutor_repository.dart';

/// A scrolling list of tutors with a search box, grouped by course taught.
class TutorDirectory extends StatefulWidget {
  final List<TutorAccount> tutors;
  final Widget Function(TutorRow row) rowBuilder;

  const TutorDirectory({
    super.key,
    required this.tutors,
    required this.rowBuilder,
  });

  /// The same list in a dialog. Returns the tutor tapped, or null.
  static Future<TutorAccount?> pick(
    BuildContext context, {
    required String title,
    required List<TutorAccount> tutors,
  }) =>
      showDialog<TutorAccount>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          contentPadding: const EdgeInsets.only(top: 12),
          content: SizedBox(
            width: double.maxFinite,
            height: MediaQuery.sizeOf(c).height * 0.6,
            child: TutorDirectory(
              tutors: tutors,
              rowBuilder: (row) => ListTile(
                title: Text(row.tutor.name),
                subtitle: row.subjects.isEmpty ? null : Text(row.subjects),
                onTap: () => Navigator.pop(c, row.tutor),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );

  @override
  State<TutorDirectory> createState() => _TutorDirectoryState();
}

class _TutorDirectoryState extends State<TutorDirectory> {
  late final _assignments = TutorRepository().watchAllAssignments();
  late final _subjects = StructureRepository().watchAllSubjects();
  String _query = '';

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search tutor, course or subject',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<TutorAssignment>>(
              stream: _assignments,
              builder: (context, assigned) => StreamBuilder<List<Subject>>(
                stream: _subjects,
                builder: (context, subjects) {
                  if (assigned.hasError || subjects.hasError) {
                    return const Center(
                        child: Text('Could not load. Try again.'));
                  }
                  if (!assigned.hasData || !subjects.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return _list(groupTutors(
                    widget.tutors,
                    assigned.data!,
                    subjects.data!,
                    query: _query,
                  ));
                },
              ),
            ),
          ),
        ],
      );

  Widget _list(List<TutorGroup> groups) {
    if (groups.isEmpty) return const Center(child: Text('No tutor matches.'));
    final items = <Widget>[
      for (final group in groups) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            '${group.heading} (${group.rows.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        for (final row in group.rows)
          KeyedSubtree(
            key: ValueKey('${group.heading}/${row.tutor.id}'),
            child: widget.rowBuilder(row),
          ),
      ],
    ];
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, i) => items[i],
    );
  }
}
