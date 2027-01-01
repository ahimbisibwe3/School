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
}
