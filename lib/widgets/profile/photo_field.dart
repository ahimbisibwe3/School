import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'pick_photo.dart';
import 'profile_avatar.dart';

/// The profile photo picker, used by every role: any jpg or png, shrunk to a
/// small square before it is kept.
class PhotoField extends StatelessWidget {
  final String name;
  final Uint8List? bytes;
  final ValueChanged<Uint8List?> onChanged;

  const PhotoField({
    super.key,
    required this.name,
    required this.bytes,
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context) async {
    final photo = await pickPhoto(context);
    if (photo != null) onChanged(photo);
  }

  @override
  Widget build(BuildContext context) {
    final photo = bytes;
    return Column(
      children: [
        CircleAvatar(
          radius: 48,
          backgroundImage: photo == null ? null : MemoryImage(photo),
          child: photo == null
              ? Text(initialsOf(name), style: const TextStyle(fontSize: 28))
              : null,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => _pick(context),
              child: Text(photo == null ? 'Add photo' : 'Change photo'),
            ),
            if (photo != null)
              TextButton(
                onPressed: () => onChanged(null),
                child: const Text('Remove'),
              ),
          ],
        ),
      ],
    );
  }
}
