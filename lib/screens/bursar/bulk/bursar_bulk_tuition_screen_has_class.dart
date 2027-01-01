// ignore_for_file: invalid_use_of_protected_member
part of 'bursar_bulk_tuition_screen.dart';

extension _BursarBulkTuitionScreenStateHasClass on _BursarBulkTuitionScreenState {
  bool get _hasClass => _track != null && _year != null && _semester != null;

  /// Runs [action], showing that it is working and why it failed.
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
    });
    try {
      await action();
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmBigChange(int before, int after) async {
    final percent = ((after - before).abs() * 100 / before).round();
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Is this amount right?'),
        content: Text(
          'The tuition changes from ${formatUgx(before)} to '
          '${formatUgx(after)}, ${after > before ? 'up' : 'down'} $percent%.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  void _cancelEdit() => _chooseClass(_track, _year, _semester);
}
