// ignore_for_file: invalid_use_of_protected_member
part of 'notification_compose_screen.dart';

extension _ComposeFields on _NotificationComposeScreenState {
  Widget _recipientField(List<NotificationRecipient> recipients) {
    return DropdownButtonFormField<NotificationRecipient>(
      initialValue: _recipient,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Recipient'),
      items: [
        for (final recipient in recipients)
          DropdownMenuItem(
            value: recipient,
            child: Text('${recipient.name} · ${recipient.role}'),
          ),
      ],
      onChanged: _sending
          ? null
          : (value) => setState(() => _recipient = value),
      validator: (value) =>
        value == null ? 'Choose a recipient' : null,
    );
  }

  List<Widget> _messageFields() {
    return [
      TextFormField(
        controller: _title,
        maxLength: 100,
        decoration: const InputDecoration(
          labelText: 'Title',
          border: OutlineInputBorder(),
        ),
        validator: (value) => (value ?? '').trim().isEmpty
            ? 'Enter a title'
            : null,
      ),
      TextFormField(
        controller: _body,
        minLines: 3,
        maxLines: 8,
        maxLength: 1000,
        decoration: const InputDecoration(
          labelText: 'Message',
          alignLabelWithHint: true,
          border: OutlineInputBorder(),
        ),
        validator: (value) => (value ?? '').trim().isEmpty
            ? 'Enter a message'
            : null,
      ),
    ];
  }

  Widget _sendButton() {
    return FilledButton.icon(
      onPressed: _sending ? null : _send,
      icon: _sending
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.send),
      label: Text(_sending ? 'Sending…' : 'Send notification'),
    );
  }
}
