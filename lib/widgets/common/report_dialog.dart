import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/safety_repository.dart';
import '../../providers/auth_provider.dart';

/// Asks why, then sends a report to the Principal and Directors.
Future<void> reportContent(
  BuildContext context, {
  required String kind,
  required String targetId,
  required String excerpt,
  String authorName = '',
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final auth = context.read<AuthProvider>();
  if (auth.firebaseUser == null) {
    messenger.showSnackBar(const SnackBar(
        content: Text('Sign in to report, or contact the school.')));
    return;
  }
  final reason = await showDialog<String>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: const Text('Why are you reporting this?'),
      children: [
        for (final r in const [
          'Bullying or harassment',
          'Sexual or violent content',
          'False or misleading',
          'Spam',
          'Something else',
        ])
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialog).pop(r),
            child: Text(r),
          ),
      ],
    ),
  );
  if (reason == null) return;
  try {
    await SafetyRepository().report(
      kind: kind,
      targetId: targetId,
      excerpt: excerpt,
      reason: reason,
      authorName: authorName,
      byName: auth.staffAccount?.name ?? auth.firebaseUser?.displayName ?? '',
    );
    messenger.showSnackBar(const SnackBar(content: Text('Report sent.')));
  } on Exception {
    messenger.showSnackBar(
        const SnackBar(content: Text('Could not send the report. Try again.')));
  }
}
