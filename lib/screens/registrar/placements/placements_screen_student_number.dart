part of 'placements_screen.dart';

extension _PlacementsScreenStateStudentNumber on _PlacementsScreenState {
  String get _studentNumber => widget.student.studentNumber;

  void _say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  /// The dialog saves, so that nothing typed is lost if saving fails.
  Future<void> _edit([Placement? placement]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PlacementDialog(
        repository: _repository,
        studentNumber: _studentNumber,
        placement: placement,
      ),
    );
    if (saved == true && mounted) _say('Placement saved.');
  }

  Future<void> _delete(Placement placement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this placement?'),
        content: Text(placement.hospital),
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
      await _repository.delete(_studentNumber, placement.id);
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
    }
  }
}
