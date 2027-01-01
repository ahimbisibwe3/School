// ignore_for_file: invalid_use_of_protected_member
part of 'class_list_screen.dart';

extension _ClassListScreenStateBody on _ClassListScreenState {
  Widget _body(List<StudentRecord> students, List<Subject> subjects) {
    final studying = [
      for (final r in students)
        if (r.isActive || r.status == StudentStatus.retake)
          (
            programType: r.programType,
            setNumber: r.setNumber,
            year: r.year,
            semester: r.semester,
          ),
    ];
    final classes = deriveClasses(studying);

    List<Subject> unitsOf(ClassGroup c) => [
          for (final s in subjects)
            if (s.programType == c.programType &&
                s.year == c.year &&
                s.semester == c.semester)
              s,
        ];

    bool matches(ClassGroup c) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      if ('${c.title} ${c.setTitle}'.toLowerCase().contains(q)) return true;
      return unitsOf(c).any((s) => s.name.toLowerCase().contains(q));
    }

    final shown = sortClasses([for (final c in classes) if (matches(c)) c], _sort);
    final children = <Widget>[];
    String? heading;
    for (final c in shown) {
      final next = c.headingFor(_sort);
      if (next != null && next != heading) {
        heading = next;
        children.add(_Heading(next));
      }
      final units = unitsOf(c).length;
      children.add(
        ListTile(
          title: Text(c.rowTitle(_sort)),
          subtitle: Text(c.rowSubtitle(_sort, units)),
          trailing: _UnitsChip(units),
          onTap: () => widget.onOpen(context, c),
        ),
      );
    }
    if (children.isEmpty) {
      children.add(
        AppEmptyState(
          icon: Icons.groups_outlined,
          title: _query.isEmpty ? 'No classes yet' : 'Nothing found',
          message: _query.isEmpty
              ? 'Classes appear here once students are placed in a set.'
              : 'No class or unit matches "$_query".',
        ),
      );
    }

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
              hintText: 'Search a class or unit',
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SegmentedButton<ClassSort>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ClassSort.byDefault, label: Text('Default')),
              ButtonSegment(value: ClassSort.bySet, label: Text('By set')),
              ButtonSegment(value: ClassSort.byCourse, label: Text('By course')),
            ],
            selected: {_sort},
            onSelectionChanged: (s) => setState(() => _sort = s.first),
          ),
        ),
        ...children,
      ],
    );
  }
}
