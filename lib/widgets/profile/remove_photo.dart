import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/repositories/profile_repository.dart';

/// Principal level: confirms, then takes an unsuitable photo down.
Future<void> removeProfilePhoto(
  BuildContext context, {
  required String uid,
  required String name,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final sure = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Remove the photo of $name?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Remove'),
        ),
      ],
    ),
  );
  if (sure != true) return;
  var message = 'Photo removed.';
  try {
    await ProfileRepository().removePhoto(uid);
  } on AppFailure catch (e) {
    message = e.message;
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
