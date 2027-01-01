part of 'class_screen.dart';

extension _ClassScreenStateBody on _ClassScreenState {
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
}
