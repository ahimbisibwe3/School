// ignore_for_file: invalid_use_of_protected_member
part of 'timetable_list_screen.dart';

extension _TimetableListBodyStateCanEdit on _TimetableListBodyState {
  bool get _canEdit => widget.mode == TimetableListMode.registrar;

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    try {
      await next;
    } catch (_) {
      // The FutureBuilder shows the error.
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _open(Timetable t) async {
    if (_canEdit) {
      await context.push(AppRoutes.registrarTimetableEdit(t.id));
      if (mounted) _refresh();
    } else {
      await context.push(AppRoutes.timetableView(t.id));
    }
  }
}
