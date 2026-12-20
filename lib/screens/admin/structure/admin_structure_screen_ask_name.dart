// ignore_for_file: invalid_use_of_protected_member
part of 'admin_structure_screen.dart';

extension _AdminStructureScreenStateAskName on _AdminStructureScreenState {
  Future<String?> _askName(String current) => showDialog<String>(
        context: context,
        builder: (_) => NameDialog(current),
      );

  void _say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _addUnits(Map<CourseUnit, String> units) async {
    setState(() => _isSubmitting = true);
    try {
      await _repository.addStandardSubjects(
        programType: _selectedTrack!,
        year: _selectedYear!,
        semester: _selectedSemester!,
        units: units,
      );
      if (mounted) _say('Added ${units.length} subjects.');
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
    } catch (_) {
      if (mounted) _say('Could not add the subjects. Check your connection.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _editSubject(Subject subject) async {
    final name = await _askName(subject.name);
    if (name == null || name == subject.name || !mounted) return;
    try {
      await _repository.renameSubject(subject.id, name);
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
    } catch (_) {
      if (mounted) _say('Could not save the change. Check your connection.');
    }
  }

  /// Edits the topics a subject is divided into, for tutors who share it.
  Future<void> _editTopics(Subject subject) async {
    final topics = await showDialog<List<String>>(
      context: context,
      builder: (_) => SubjectTopicsDialog(
        subjectName: subject.name,
        topics: subject.topics,
      ),
    );
    if (topics == null || !mounted) return;
    try {
      await _repository.setTopics(subject.id, topics);
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
    } catch (_) {
      if (mounted) _say('Could not save the topics. Check your connection.');
    }
  }
}
