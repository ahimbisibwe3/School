part of 'student_detail_screen.dart';

extension _StudentDetailStudyChildren on _StudentDetailScreenState {
  List<Widget> _academicChildren(BuildContext context) {
    return [
    _heading('Subjects this semester'),
    _section<List<(Subject, String)>>(
      _subjects,
      (subjects) => [
        if (subjects.isEmpty) const Text('No subjects set up.'),
        for (final (subject, tutors) in subjects)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(subject.name),
            subtitle: Text(
              tutors.isEmpty ? 'No tutor assigned' : 'Tutor: $tutors',
            ),
          ),
      ],
    ),
    _heading('Coursework'),
    _section<List<CourseworkEntry>>(
      _coursework,
      (entries) => [
        if (entries.isEmpty)
          const Text('No coursework recorded.')
        else
          CourseworkList(entries: entries, showStatus: true),
      ],
    ),
    // The Registrar and his assistants prepare documents.
    if (StaffAccess.of(context).canPrepareDocuments) ...[
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => context.push(
          AppRoutes.registrarDocuments,
          extra: _student,
        ),
        icon: const Icon(Icons.picture_as_pdf),
        label: const Text('Result slip or transcript'),
      ),
    ],
    ];
  }

  List<Widget> _timetableChildren(BuildContext context) {
    return [
    _heading('Timetables'),
    _section<List<Timetable>>(
      _timetables,
      (timetables) => [
        if (timetables.isEmpty) const Text('No timetables for this class.'),
        for (final t in timetables)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(t.type.icon),
            title: Text(t.title),
            subtitle: Text(
              t.isPublished ? t.type.label : '${t.type.label} · Draft',
            ),
            onTap: () => context.push(AppRoutes.timetableView(t.id)),
          ),
      ],
    ),
    if (_fees case final fees?) ...[
      _heading('Tuition'),
      _section(
        fees,
        (records) => [
          if (records.isEmpty) const Text('No fee records.'),
          for (final fee in records)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Year ${fee.year}, Semester ${fee.semester}'),
              subtitle: Text(
                'Paid ${formatUgx(fee.paid)} of ${formatUgx(fee.tuition)}'
                ' · ${fee.status.label}',
              ),
              onTap: () => context.push(
                AppRoutes.principalFeeRecord,
                extra: fee.id,
              ),
            ),
        ],
      ),
    ],
    ];
  }
}
