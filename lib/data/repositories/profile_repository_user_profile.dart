part of 'profile_repository.dart';

/// A staff member's or tutor's phone and photo (`profiles/{uid}`).
class UserProfile {
  final String phone;
  final Uint8List? photo;

  /// True only when the person chose Remove.
  final bool removePhoto;

  const UserProfile({this.phone = '', this.photo, this.removePhoto = false});
}
