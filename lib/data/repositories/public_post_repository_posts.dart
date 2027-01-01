part of 'public_post_repository.dart';

extension PublicPostRepositoryPosts on PublicPostRepository {
  CollectionReference<Map<String, dynamic>> get _posts =>
      _firestore.collection('public_posts');

  /// Latest published posts, optionally for one category.
  Future<List<PublicPost>> fetchPublished({
    PublicCategory? category,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query =
        _posts.where('status', isEqualTo: 'published');
    if (category != null) {
      query = query.where('category', isEqualTo: category.name);
    }
    final snap =
        await query.orderBy('createdAt', descending: true).limit(limit).get();
    return snap.docs.map(PublicPost.fromFirestore).toList();
  }

  /// Published calendar events from today onward, soonest first.
  Future<List<PublicPost>> fetchUpcomingEvents({int limit = 50}) async {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final snap = await _posts
        .where('status', isEqualTo: 'published')
        .where('category', isEqualTo: PublicCategory.event.name)
        .where(
          'eventDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfToday),
        )
        .orderBy('eventDate')
        .limit(limit)
        .get();
    return snap.docs.map(PublicPost.fromFirestore).toList();
  }

  /// Older tutor posts still waiting for approval. Principal / Deputy only.
  Future<List<PublicPost>> fetchPending({int limit = 50}) async {
    final snap = await _posts
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map(PublicPost.fromFirestore).toList();
  }

  /// Count pending posts with one aggregate read.
  Future<int> countPending() async {
    final agg = await _posts.where('status', isEqualTo: 'pending').count().get();
    return agg.count ?? 0;
  }

  /// Publishes a post that is still pending, as it is now: used when the
  /// Principal approves the Deputy's request.
  Future<void> publishPending(String postId) async {
    final Map<String, dynamic>? data;
    try {
      data = (await _posts.doc(postId).get()).data();
    } on FirebaseException {
      throw const UnknownFailure('Could not load the post. Try again.');
    }
    if (data == null || data['status'] != PostStatus.pending.name) {
      throw const UnknownFailure('This post is no longer waiting.');
    }
    await moderate(postId, PostStatus.published);
  }
}
