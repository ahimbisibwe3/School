import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/services/device_access_api.dart';
import 'device_access_flow.dart';

/// A senior gives someone a new access code (lost phone or lost code, or a
/// first code for staff added after registration was closed). The Worker
/// decides who may do this for whom and records every issue. The code is
/// shown once, to be handed over in person or in a private message.
///
/// Set [askFirst] to false for staff just added: straight to the code.
Future<void> issueAccessCodeFor(
  BuildContext context, {
  required String uid,
  required String name,
  bool askFirst = true,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  if (askFirst) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('New access code for $name?'),
        content: const Text(
          'Their old code stops working at once. Confirm it is really '
          'them first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Issue code'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
  }

  final api = DeviceAccessApi();
  final String code;
  try {
    code = await api.issueCodeFor(uid);
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text(DeviceAccessFlow.messageFor(e))),
    );
    return;
  } finally {
    api.close();
  }
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text('Access code for $name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Share this code with $name privately. It is shown once, and '
              'they will set a new one when they sign in.',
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
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: code)),
            child: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    ),
  );
}
