import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/student_photo_repository.dart';
import 'profile_avatar.dart';

/// A student's round daily photo, or their initials.
class StudentAvatar extends StatelessWidget {
  final String admissionKey;
  final String name;
  final double radius;

  const StudentAvatar({
    super.key,
    required this.admissionKey,
    required this.name,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: ProfileRepository.changes,
        builder: (_, __, ___) => FutureBuilder<Uint8List?>(
          future: StudentPhotoRepository().photoOf(admissionKey),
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
