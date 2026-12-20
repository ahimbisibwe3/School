part of 'public_post.dart';

extension PublicCategoryInfo on PublicCategory {
  /// Singular label, used on cards, the detail screen and the composer.
  String get label {
    switch (this) {
      case PublicCategory.announcement:
        return 'Announcement';
      case PublicCategory.event:
        return 'Calendar event';
      case PublicCategory.sports:
        return 'Sports';
      case PublicCategory.graduation:
        return 'Graduation';
      case PublicCategory.performance:
        return 'Performance';
      case PublicCategory.gallery:
        return 'Gallery';
      case PublicCategory.info:
        return 'School info';
    }
  }

  IconData get icon {
    switch (this) {
      case PublicCategory.announcement:
        return Icons.campaign;
      case PublicCategory.event:
        return Icons.event;
      case PublicCategory.sports:
        return Icons.sports_soccer;
      case PublicCategory.graduation:
        return Icons.school;
      case PublicCategory.performance:
        return Icons.theater_comedy;
      case PublicCategory.gallery:
        return Icons.photo_library;
      case PublicCategory.info:
        return Icons.info;
    }
  }
}
