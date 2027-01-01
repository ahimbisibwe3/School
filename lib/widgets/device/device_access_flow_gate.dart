part of 'device_access_flow.dart';

/// On a new phone, once registration is closed, nobody gets in without their
/// access code: the person is signed out if they cancel or are locked out.
/// Using the code also remembers the phone and shows the replacement code.
/// Returns false when the person was signed out. Any other trouble (offline,
/// server down) throws, so [runOnce] asks again at the next opening.
Future<bool> _passGate(
  BuildContext context,
  DeviceAccessApi api,
  String uid,
) async {
  final known = (await api.devices()).any((d) => d.current);
  final open = known ? true : await RegistrationRepository().fetchOpenOrNull();
  switch (DeviceAccessFlow.decideGate(
    deviceKnown: known,
    registrationOpen: open,
  )) {
    case DeviceGate.none:
      return true;
    case DeviceGate.tryLater:
      throw StateError('Registration could not be read.');
    case DeviceGate.askCode:
      break;
  }
  if (!context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  final auth = context.read<AuthProvider>();
  var message = 'An access code is needed to use a new device.';
  var remembered = false;
  try {
    remembered = await DeviceAccessFlow.rememberThisDevice(context, api);
  } on DeviceAccessFailure catch (e) {
    if (e.status != 429) rethrow;
    message = e.message;
  }
  if (remembered) {
    // The code already remembered this phone, so do not ask again.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(DeviceAccessFlow._rememberKey(uid), 'yes');
    return true;
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
  await auth.signOut();
  return false;
}

// The code is never kept on the server in readable form, so a code that was
// issued but not confirmed (app closed first) is replaced by a fresh one.
Future<void> _ensureCode(BuildContext context, DeviceAccessApi api) async {
  final status = await api.codeStatus();
  if (status.exists && status.confirmed) return;
  final code = await api.createCode();
  if (!context.mounted) return;
  await DeviceAccessFlow.showCodeDialog(context, code);
  await api.confirmCode();
}

Future<void> _ensureDevice(
  BuildContext context,
  DeviceAccessApi api,
  String uid,
) async {
  final prefs = await SharedPreferences.getInstance();
  final answer = prefs.getString(DeviceAccessFlow._rememberKey(uid));
  if (answer == 'no') return;
  if (!context.mounted) return;
  if (answer == null) {
    final yes = await DeviceAccessFlow.askRemember(context);
    await prefs.setString(
      DeviceAccessFlow._rememberKey(uid),
      yes ? 'yes' : 'no',
    );
    if (!yes || !context.mounted) return;
  }
  if (!context.mounted) return;
  await DeviceAccessFlow.rememberThisDevice(context, api);
}
