// ignore_for_file: invalid_use_of_protected_member
part of 'classes_screen.dart';

extension _ClassesScreenStateBody on _ClassesScreenState {
  Widget _body(
    List<StudentRecord> records,
    List<Subject> subjects,
    List<TutorAssignment> assignments,
    List<TutorAccount> tutors,
  ) {
    final studying = [
      for (final r in records)
        if (r.isActive || r.status == StudentStatus.retake)
          (
            programType: r.programType,
            setNumber: r.setNumber,
            year: r.year,
            semester: r.semester,
          ),
    ];
    final classes = deriveClasses(studying);
    final retake = retakeSetsOf(studying);
    final tutorNames = {for (final t in tutors) t.id: t.name};

    List<Subject> subjectsOf(ClassGroup c) => [
          for (final s in subjects)
            if (s.programType == c.programType &&
                s.year == c.year &&
                s.semester == c.semester)
              s,
        ];

    int toFix(ClassGroup c) {
      var n = 0;
      for (final s in subjectsOf(c)) {
        final mine = [for (final a in assignments) if (a.subjectId == s.id) a];
        if (!checkSubject(topics: s.topics, assignments: mine).isComplete) n++;
      }
      return n;
    }

    bool matches(ClassGroup c) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      if ('${c.title} ${c.setTitle}'.toLowerCase().contains(q)) return true;
      for (final s in subjectsOf(c)) {
        if (s.name.toLowerCase().contains(q)) return true;
        for (final a in assignments) {
          if (a.subjectId == s.id &&
              (tutorNames[a.tutorId] ?? '').toLowerCase().contains(q)) {
            return true;
          }
        }
      }
      return false;
    }

    final shown = sortClasses([for (final c in classes) if (matches(c)) c], _sort);

    Widget row(ClassGroup c) {
      final count = subjectsOf(c).length;
      final fix = toFix(c);
      return ListTile(
        title: Text(c.rowTitle(_sort)),
        subtitle: Text(c.rowSubtitle(_sort, count)),
        trailing: _StatusChip(subjectCount: count, toFix: fix),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ClassScreen(group: c)),
        ),
      );
    }

    final children = <Widget>[];
    String? heading;
    for (final c in shown) {
      final next = c.headingFor(_sort);
      if (next != null && next != heading) {
        heading = next;
        children.add(_Heading(next));
      }
      children.add(row(c));
    }
    if (children.isEmpty) {
      children.add(
        AppEmptyState(
          icon: Icons.account_tree_outlined,
          title: _query.isEmpty ? 'No classes yet' : 'Nothing found',
          message: _query.isEmpty
              ? 'Classes appear here once students are placed in a set.'
              : 'No class, subject or tutor matches "$_query".',
        ),
      );
    }
    if (retake.isNotEmpty && _query.isEmpty) {
      children.add(const _Heading('Retake sets'));
      for (final r in retake) {
        children.add(
          ListTile(
            title: Text('${r.series.label} · Set ${setLabel(r.setNumber)}'),
            subtitle: Text(
              '${r.studentCount} student${r.studentCount == 1 ? '' : 's'} · '
              'attend only the failed subject, with the juniors in the class '
              'that teaches it',
            ),
          ),
        );
      }
    }

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
              hintText: 'Search a class, subject or tutor',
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
        const SizedBox(height: 24),
      ],
    );
  }
}
