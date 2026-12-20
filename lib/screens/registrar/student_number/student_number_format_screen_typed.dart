// ignore_for_file: invalid_use_of_protected_member
part of 'student_number_format_screen.dart';

extension _StudentNumberFormatScreenStateTyped on _StudentNumberFormatScreenState {
  List<String> get _typed => [
        for (final c in _fields)
          if (c.text.trim().isNotEmpty) StudentNumber.normalize(c.text),
      ];

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
    });
    try {
      await action();
    } on SentForApproval catch (e) {
      // Queued, not an error.
      _note = e.message;
    } on AppFailure catch (e) {
      _error = e;
    } catch (_) {
      _error = const UnknownFailure('Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
