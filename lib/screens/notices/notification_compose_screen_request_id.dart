// ignore_for_file: invalid_use_of_protected_member
part of 'notification_compose_screen.dart';

extension _NotificationComposeScreenStateRequestId on _NotificationComposeScreenState {
  String _requestId() {
    final random = Random.secure();
    final suffix =
      List.generate(24, (_) => random.nextInt(16).toRadixString(16)).join();
    return '${DateTime.now().microsecondsSinceEpoch}_$suffix';
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final recipient = _recipient;
    if (recipient == null) {
      setState(() => _error = const UnknownFailure('Choose a recipient.'));
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await _api.send(
        requestId: _requestId(),
        toUid: recipient.uid,
        title: _title.text.trim(),
        body: _body.text.trim(),
        sensitive: _sensitive,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification sent.')),
      );
      context.pop(true);
    } on AppFailure catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}
