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

  /// The Add subject button. Drag it anywhere on the screen; tap to add.
  Widget _movableAddSubject(BoxConstraints box) {
    const width = 160.0;
    const height = 56.0;
    final maxX = (box.maxWidth - width).clamp(0.0, double.infinity);
    final maxY = (box.maxHeight - height).clamp(0.0, double.infinity);
    final start = _addButtonAt ?? Offset(maxX - 16, maxY - 24);
    final x = start.dx.clamp(0.0, maxX);
    final y = start.dy.clamp(0.0, maxY);
    return Positioned(
      left: x,
      top: y,
      child: GestureDetector(
        onPanUpdate: (drag) => setState(() {
          _addButtonAt = Offset(
            (x + drag.delta.dx).clamp(0.0, maxX),
            (y + drag.delta.dy).clamp(0.0, maxY),
          );
        }),
        child: FloatingActionButton.extended(
          heroTag: null,
          onPressed: _openAddSubject,
          icon: const Icon(Icons.add),
          label: const Text('Add subject'),
        ),
      ),
    );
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
