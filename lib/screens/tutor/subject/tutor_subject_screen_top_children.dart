// ignore_for_file: invalid_use_of_protected_member

part of 'tutor_subject_screen.dart';

extension _TutorSubjectTopChildren on _TutorSubjectScreenState {
  List<Widget> _appBarActions(BuildContext context, Subject subject) {
    return [
      IconButton(
        icon: const AppIcon(AppIcons.comments),
        tooltip: 'Student questions',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TutorQuestionsScreen(subject: subject),
          ),
        ),
      ),
      IconButton(
        icon: const Icon(Icons.upload_file),
        tooltip: 'Upload content',
        onPressed: () =>
            context.push('/tutor/upload', extra: subject),
      ),
    ];
  }

  List<Widget> _headerChildren(BuildContext context, Subject subject, String trackLabel) {
    return [
      // Subject context header
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(
          '$trackLabel · Year ${subject.year}, Semester ${subject.semester}',
          style: AppTypography.caption(context),
        ),
      ),

      SubjectProgressCard(
        subject: subject,
        tutorId: context.read<AuthProvider>().firebaseUser?.uid,
      ),

      // Categories the tutors have used on this subject's files.
      ContentTypeFilterChips(
        subjectId: subject.id,
        activeCategory: _activeCategory,
        onCategoryChanged: (c) => setState(() => _activeCategory = c),
      ),

      if (subject.topics.isNotEmpty)
        TopicFilterChips(
          topics: subject.topics,
          active: _topicFilter,
          onChanged: (t) => setState(() => _topicFilter = t),
        ),

      const Divider(height: 1),
    ];
  }
}
