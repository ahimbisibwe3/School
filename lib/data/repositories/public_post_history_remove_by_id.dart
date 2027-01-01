part of 'public_post_history.dart';

extension PublicPostHistoryRepositoryRemoveById on PublicPostHistoryRepository {
  Future<void> removeById({
    required String postId,
    required String authorId,
    required String postTitle,
    required String adminName,
    String reason = '',
  }) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.postRemove,
      target: postId,
      summary: () async => 'Remove the post "$postTitle"',
      payload: () => {
      'postId': postId,
      'authorId': authorId,
      'title': postTitle,
      'reason': reason.trim(),
    },
    );
    final uid = _uid();
    final why = reason.trim();
    try {
      final batch = _firestore.batch();
      batch.update(_posts.doc(postId), {
        'status': PostStatus.removed.name,
        'removedBy': uid,
        'removedByName': adminName,
        'removedAt': FieldValue.serverTimestamp(),
        if (why.isNotEmpty) 'removedReason': why,
      });
      // A notice to yourself is not allowed, and not needed.
      if (authorId != uid) {
        batch.set(
          _firestore.collection('notices').doc(),
          NoticeRepository.build(
            toUid: authorId,
            kind: NoticeKind.postRemoved,
            title: 'Your post was removed',
            body: 'An administrator removed your post "$postTitle".'
                '${why.isEmpty ? '' : ' Reason: $why'}',
            fromUid: uid,
            fromName: adminName,
            ref: (type: 'public_post', id: postId),
          ),
        );
      }
      await batch.commit();
    } catch (e) {
      throw _mapError(e);
    }
  }

  /// All posts, newest first. Registrar and Principal level.
  Future<List<PublicPost>> fetchLog({int limit = 50}) async {
    try {
      final snap =
          await _posts.orderBy('createdAt', descending: true).limit(limit).get();
      return snap.docs.map(PublicPost.fromFirestore).toList();
    } catch (e) {
      throw _mapError(e);
    }
  }

  /// Earlier versions, oldest first. Owner and log readers.
  Future<List<PostVersion>> fetchVersions(String postId) async {
    try {
      final snap =
          await _posts.doc(postId).collection('versions').orderBy('version').get();
      return [for (final d in snap.docs) PostVersion.fromMap(d.data())];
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
