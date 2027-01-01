part of 'public_post.dart';

extension PublicPostIsPublished on PublicPost {
  bool get isPublished => status == PostStatus.published;

  bool get wasEdited => version > 1;

  String get authorRoleLabel {
    switch (authorRole) {
      case 'principal':
        return 'Principal';
      case 'deputyPrincipal':
        return 'Deputy Principal';
      case 'registrar':
        return 'Registrar';
      case 'bursar':
        return 'Bursar';
      case 'tutor':
        return 'Tutor';
      default:
        return 'Staff';
    }
  }
}
