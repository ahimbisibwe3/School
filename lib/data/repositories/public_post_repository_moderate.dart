part of 'public_post_repository.dart';

extension PublicPostRepositoryModerate on PublicPostRepository {
  /// Principal / Deputy: publish or archive an older pending post.
  Future<void> moderate(String postId, PostStatus status) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.postReview,
      target: postId,
      summary: () async => 
        '${status == PostStatus.published ? 'Publish' : 'Archive'} the post '
        '"${await recordLabel('public_posts/$postId', field: 'title')}"',
      payload: () => {'postId': postId, 'status': status.name},
    );
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    try {
      await _posts.doc(postId).update({
        'status': status.name,
        'reviewedBy': uid,
        'reviewedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw _mapError(e);
    }
  }

  /// An author withdrawing their own post.
  Future<void> withdraw(String postId) async {
    await ConnectivityGuard.requireOnline();
    try {
      await _posts.doc(postId).update({'status': PostStatus.archived.name});
    } catch (e) {
      throw _mapError(e);
    }
  }

  AppFailure _mapError(Object e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return const UnauthorizedActionFailure(
        'You do not have permission to do that.',
      );
    }
    if (e is AppFailure) return e;
    return const UnknownFailure('Something went wrong. Please try again.');
  }
}
