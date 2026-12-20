part of 'admin_structure_screen.dart';

extension _AdminStructureActions on _AdminStructureScreenState {
  /// "Add subject" for the chosen class.
  Future<void> _openAddSubject() async {
    final track = _selectedTrack;
    final year = _selectedYear;
    final semester = _selectedSemester;
    if (track == null || year == null || semester == null) {
      _say('Choose the class first: pick the program, year and semester.');
      return;
    }
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => AddSubjectDialog(
        repository: _repository,
        track: track,
        year: year,
        semester: semester,
      ),
    );
    if (added == true) _say('Subject added.');
  }

  Future<void> _confirmDeleteSubject(Subject subject) async {
    // Confirm first; files and assignments are not removed.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this subject?'),
        content: Text(
          '"${subject.name}" (Year ${subject.year}, Semester '
          '${subject.semester}) will be removed. Any content or tutor '
          'assignments already linked to it will NOT be cleaned up '
          'automatically. It goes to Trash, where you can restore it until '
          'the semester ends.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _repository.deleteSubject(subject.id);
    } on SentForApproval catch (e) {
      // Queued, not an error.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete subject: $e')),
        );
      }
    }
  }
}
