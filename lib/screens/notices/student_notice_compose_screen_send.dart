// ignore_for_file: invalid_use_of_protected_member
part of 'student_notice_compose_screen.dart';

extension _StudentNoticeComposeScreenStateSend on _StudentNoticeComposeScreenState {
  Future<void> _send() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      await _api.sendStudentNotice(
        requestId: _requestId,
        title: _title.text,
        body: _body.text,
        programmes: [for (final p in _programmes) p.name],
        years: _years.toList(),
      );
      messenger.showSnackBar(const SnackBar(content: Text('Notice sent.')));
      if (mounted) navigator.pop();
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _chip<T>(Set<T> chosen, T value, String label) => FilterChip(
        label: Text(label),
        selected: chosen.contains(value),
        onSelected: (on) => setState(
          () => on ? chosen.add(value) : chosen.remove(value),
        ),
      );
}
