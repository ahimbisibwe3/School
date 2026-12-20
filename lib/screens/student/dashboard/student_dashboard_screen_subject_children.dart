part of 'student_dashboard_screen.dart';

extension _StudentDashboardSubjectChildren on _StudentDashboardScreenState {
  List<Widget> _subjectChildren(BuildContext context, StudentRecord student) {
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Text(
          'Your Subjects',
          style: AppTypography.heading3(context),
        ),
      ),

      StreamBuilder<List<Subject>>(
        stream: StructureRepository()
            .watchSubjectsForTrack(student.programType),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoadingIndicator();
          }

          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }

          final allSubjects = snapshot.data ?? [];
          final subjects = allSubjects
              .where(
                (s) =>
                    s.year == student.year &&
                    s.semester == student.semester,
              )
              .toList();

          if (subjects.isEmpty) {
            return const AppEmptyState(
              icon: Icons.book_outlined,
              title: 'No subjects yet',
              message:
                  'No subjects are set up for your year and semester yet. '
                  'Check back later.',
            );
          }

          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: subjects.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 72),
            itemBuilder: (context, index) {
              final subject = subjects[index];
              return SubjectTile(
                subject: subject,
                onTap: () => context.push(
                  AppRoutes.studentSubject,
                  extra: subject,
                ),
              );
            },
          );
        },
      ),
    ];
  }
}
