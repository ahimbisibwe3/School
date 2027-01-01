part of 'placements_screen.dart';

extension _PlacementsScreenStateAdmissionNumber on _PlacementsScreenState {
  String get _admissionNumber => widget.student.admissionNumber;

  void _say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  /// The dialog saves, so that nothing typed is lost if saving fails.
  Future<void> _edit([Placement? placement]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PlacementDialog(
        repository: _repository,
        admissionNumber: _admissionNumber,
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
      await _repository.delete(_admissionNumber, placement.id);
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
    }
  }
}
