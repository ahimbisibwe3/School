part of 'device_access_flow.dart';

Future<void> _showCodeDialog(
  BuildContext context,
  String code, {
  bool afterUse = false,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(afterUse ? 'Your new access code' : 'Your access code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              afterUse
                  ? 'The code you used no longer works. Save this new one.'
                  : 'You need this code to get into the Staff area on a new '
                        'device. It is shown only once.',
            ),
            const SizedBox(height: 16),
            Center(
              child: SelectableText(
                DeviceAccessFlow.grouped(code),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text('Write it down or keep it in a safe place.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: code)),
            child: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('I have saved it'),
          ),
        ],
      ),
    ),
  );
}

Future<String?> _askForCode(BuildContext context, {String? error}) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Access code'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Enter your personal access code to use this device.'),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Access code'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: const Text('Continue'),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}
