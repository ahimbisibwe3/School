// ignore_for_file: invalid_use_of_protected_member
part of 'uhpab_sittings_screen.dart';

extension _UhpabSittingsScreenStateNumber on _UhpabSittingsScreenState {
  String get _number => widget.student.admissionNumber;

  String get _person => widget.student.personKey;

  int get _year => widget.student.year;

  int get _semester => widget.student.semester;

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      _say(done);
    } on AppFailure catch (e) {
      _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
