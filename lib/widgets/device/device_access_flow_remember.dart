part of 'device_access_flow.dart';

Future<bool> _askRemember(BuildContext context) async {
  final yes = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Remember this device?'),
      content: const Text(
        'Remembered devices keep the Staff entry when registration is '
        'closed. Choose Yes on your own device only.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Not now'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Yes, remember'),
        ),
      ],
    ),
  );
  return yes == true;
}

Future<bool> _rememberThisDevice(
  BuildContext context,
  DeviceAccessApi api,
) async {
  String? code;
  while (true) {
    try {
      final result = await api.registerDevice(code: code);
      if (result.newCode != null && context.mounted) {
        await DeviceAccessFlow.showCodeDialog(
          context,
          result.newCode!,
          afterUse: true,
        );
        await api.confirmCode();
      }
      return true;
    } on DeviceAccessFailure catch (e) {
      if (e.status != 403 || !context.mounted) rethrow;
      // Registration is closed, or the code was wrong: ask for the code.
      final typed = await DeviceAccessFlow.askForCode(
        context,
        error: code == null ? null : e.message,
      );
      if (typed == null) return false;
      code = typed;
    }
  }
}
