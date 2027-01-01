// ignore_for_file: invalid_use_of_protected_member
part of 'student_subject_screen.dart';

extension _SubjectFilters on _StudentSubjectScreenState {
  List<Widget> _filters(Subject subject) {
    return [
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
    ];
  }
}
