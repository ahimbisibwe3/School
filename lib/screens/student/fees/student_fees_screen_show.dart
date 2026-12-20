// ignore_for_file: invalid_use_of_protected_member
part of 'student_fees_screen.dart';

extension _StudentFeesScreenStateShow on _StudentFeesScreenState {
  Future<void> _show() async {
    setState(() {
      _busy = true;
      _fees = null;
      _error = null;
    });
    try {
      final found = await _service.forStudent();
      if (mounted) setState(() => _fees = found);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The circular of the student's class in its own screen. It counts as one
  /// of the day's lookups.
  Future<void> _showCircular() async {
    setState(() => _busy = true);
    try {
      final view = await _circulars.forStudent();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CircularScreen(
            view,
            fetchFile: _circulars.fileForStudent(),
            code: _fees?.firstOrNull?.fee.paymentNumber ?? '',
          ),
        ),
      );
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
