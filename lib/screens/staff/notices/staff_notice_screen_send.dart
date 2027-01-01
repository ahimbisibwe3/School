// ignore_for_file: invalid_use_of_protected_member
part of 'staff_notice_screen.dart';

extension _StaffNoticeScreenStateSend on _StaffNoticeScreenState {
  Future<void> _send() async {
    final scope = _scope;
    if (scope == null) return;
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      final file = _withFile ? _file : null;
      if (file != null) {
        await _api.uploadNoticeFile(
          requestId: _requestId,
          fileName: file.name,
          bytes: await File(file.path!).readAsBytes(),
        );
      }
      await _api.sendStaffNotice(
        requestId: _requestId,
        title: _title.text.trim(),
        body: _body.text.trim(),
        scope: scope,
        studentOnly: _studentOnly,
        fileName: file?.name,
        eventDate: _date == null
            ? null
            : '${_date!.year}-${_date!.month.toString().padLeft(2, '0')}-${_date!.day.toString().padLeft(2, '0')}',
      );
      _say('Notice sent.');
      if (mounted) navigator.pop();
    } on AppFailure catch (e) {
      _say(e.message);
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _choice({
    required bool chosen,
    required VoidCallback onTap,
    required String title,
    String? subtitle,
  }) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        selected: chosen,
        onTap: _busy ? null : onTap,
        leading: Icon(
          chosen ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        ),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
      );
}
