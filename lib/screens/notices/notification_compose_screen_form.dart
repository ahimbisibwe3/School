// ignore_for_file: invalid_use_of_protected_member
part of 'notification_compose_screen.dart';

extension _ComposeForm on _NotificationComposeScreenState {
  Widget _form(List<NotificationRecipient> recipients) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _recipientField(recipients),
            const SizedBox(height: 16),
            ..._messageFields(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sensitive message'),
              subtitle: const Text(
                'Push notification previews will hide the message text.',
              ),
              value: _sensitive,
              onChanged: _sending
                  ? null
                  : (value) => setState(() => _sensitive = value),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              AppInlineError(failure: _error!),
            ],
            const SizedBox(height: 12),
            _sendButton(),
          ],
        ),
      ),
    );
  }
}
