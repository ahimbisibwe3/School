import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';

/// Runs a circular write and tells the person what happened. Returns true
/// when the change was saved or sent to the senior for approval.
Future<bool> circularAction(
  BuildContext context,
  Future<void> Function() action, {
  String done = 'Saved.',
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    messenger.showSnackBar(SnackBar(content: Text(done)));
    return true;
  } on SentForApproval catch (e) {
    // Queued for the senior, so not a failure.
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return true;
  } on AppFailure catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return false;
  }
}
