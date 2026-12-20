import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/repositories/profile_repository.dart';

/// Up to two initials of a name.
String initialsOf(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .take(2)
    .map((w) => w[0].toUpperCase())
    .join();

/// A person's round photo, or their initials.
class ProfileAvatar extends StatelessWidget {
  final String? uid;
  final String name;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.uid,
    required this.name,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: ProfileRepository.changes,
        builder: (_, __, ___) => FutureBuilder<Uint8List?>(
          future: uid == null ? null : ProfileRepository().photoOf(uid!),
          builder: (_, snapshot) {
            final photo = snapshot.data;
            return CircleAvatar(
              radius: radius,
              backgroundImage: photo == null ? null : MemoryImage(photo),
              child: photo == null ? Text(initialsOf(name)) : null,
            );
          },
        ),
      );
}
