part of 'student_detail_screen.dart';

extension _StudentDetailStudyChildren on _StudentDetailScreenState {
  List<Widget> _subjectsChildren(BuildContext context) {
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
    ];
  }

  List<Widget> _courseworkChildren(BuildContext context) {
    return [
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
    if (StaffAccess.of(context).isRegistrarDuty)
      OutlinedButton.icon(
        onPressed: () => _openResults(context),
        icon: const AppIcon(AppIcons.checkBoxWithCheck),
        label: const Text('Enter results'),
      ),
    // The Registrar and his assistants prepare documents.
    if (StaffAccess.of(context).canPrepareDocuments) ...[
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => context.push(
          AppRoutes.registrarDocuments,
          extra: _student,
        ),
        icon: const AppIcon(AppIcons.pageFacingUp),
        label: const Text('Result slip or transcript'),
      ),
    ],
    ];
  }

  Future<void> _openResults(BuildContext context) async {
    final student = _student;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final subjects = await StructureRepository().subjectsFor(
        student.programType,
        year: student.year,
        semester: student.semester,
      );
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ResultsStudentScreen(student: student, subjects: subjects),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not load the subjects.')),
      );
    }
  }

  List<Widget> _documentsChildren(BuildContext context) {
    return [
    if (_canUpload) ...[
      FilledButton.icon(
        onPressed: _uploadDocument,
        icon: const Icon(Icons.upload_file),
        label: const Text('Upload a document or notice'),
      ),
      _heading('Files sent'),
      _section<List<Map<String, dynamic>>>(
        _documents!,
        (docs) => [
          if (docs.isEmpty) const Text('No files sent to this student yet.'),
          for (final d in docs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(AppIcons.pageFacingUp),
              title: Text('${d['title']}'),
              subtitle: Text('${d['fileName']}'
                  '${'${d['fromName'] ?? ''}'.isEmpty ? '' : ' · ${d['fromName']}'}'),
              trailing: Chip(label: Text(_audienceLabel('${d['audience']}'))),
              onTap: () => _openDocument(d),
            ),
        ],
      ),
    ],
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
    ];
  }

  List<Widget> _tuitionChildren(BuildContext context) {
    return [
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
