part of 'public_post.dart';

/// [name] is stored; must match the rules.
enum PublicCategory {
  announcement,
  event,
  sports,
  graduation,
  performance,
  gallery,
  info,
}

/// published: public. pending: old tutor post. archived: withdrawn. deleted: by
/// owner. removed: by Principal level. Nothing is erased.
enum PostStatus { published, pending, archived, deleted, removed }
