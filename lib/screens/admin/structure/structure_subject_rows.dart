// ignore_for_file: invalid_use_of_protected_member

part of 'admin_structure_screen.dart';

extension _StructureSubjectRows on _AdminStructureScreenState {
  List<Subject> _visibleSubjects(List<Subject>? data) {
    final year = _selectedYear;
    final semester = _selectedSemester;
    final subjects =
        [
          for (final s in data ?? <Subject>[])
            if ((year == null || s.year == year) &&
                (semester == null || s.semester == semester))
              s,
        ]..sort((a, b) {
          if (a.year != b.year) return a.year - b.year;
          if (a.semester != b.semester) return a.semester - b.semester;
          return a.name.compareTo(b.name);
        });
    return subjects;
  }

  List<CourseUnit> _missingUnits(ProgramType track, List<Subject>? data) {
    final year = _selectedYear;
    final semester = _selectedSemester;
    // Whole track, so a moved unit isn't offered again.
    final all = [for (final s in data ?? <Subject>[]) (id: s.id, name: s.name)];
    final missing = year == null || semester == null
        ? <CourseUnit>[]
        : [
            for (final unit in standardUnits(track, year, semester))
              if (!hasUnit(track, unit, all)) unit,
          ];
    return missing;
  }

  Widget _subjectTile(BuildContext context, Subject subject, bool canEdit) {
    return ListTile(
      title: Text(subject.name),
      subtitle: Text(
        'Year ${subject.year} · Semester ${subject.semester}'
        '${subject.topics.isEmpty ? '' : ' · ${subject.topics.length} topic${subject.topics.length == 1 ? '' : 's'}'}',
      ),
      trailing: !canEdit
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.list_alt),
                  tooltip: 'Topics',
                  onPressed: () => _editTopics(subject),
                ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Edit subject',
                  onPressed: () => _editSubject(subject),
                ),
                if (StaffAccess.of(context).isRegistrar)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    tooltip: 'Delete subject',
                    onPressed: () => _confirmDeleteSubject(subject),
                  ),
              ],
            ),
    );
  }
}
