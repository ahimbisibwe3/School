import 'dart:async';
import '../services/approval_announcer.dart';
import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'verification_repository.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/public_post.dart';
import '../services/storage_service.dart';
import '../services/connectivity_guard.dart';

part 'public_post_repository_posts.dart';
part 'public_post_repository_moderate.dart';

/// A picture or document chosen for a new post.
typedef PostFile = ({String name, File file});

/// Public Space reads and writes. One-shot reads to save free quota.
class PublicPostRepository {
  static const _gate = VerificationGate();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  final StorageService _storage;

  PublicPostRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    StorageService? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _storage = storage ?? StorageService();

  /// A safe, unique stored name that keeps the file's extension.
  static String storedName(int index, String name) {
    final safe = name.replaceAll(RegExp(r'[\\/\x00-\x1f]'), '_');
    final short =
        safe.length > 150 ? safe.substring(safe.length - 150) : safe;
    return '${index + 1}_$short';
  }

  /// Uploads files, then publishes live. The Deputy's post is saved as
  /// pending while the Principal's Auto-verify is off and goes live when the
  /// Principal approves it; this then throws [SentForApproval].
  Future<void> create({
    required PublicCategory category,
    required String title,
    required String body,
    required String authorName,
    required String authorRole,
    DateTime? eventDate,
    String? mediaUrl,
    List<PostFile> files = const [],
    void Function(int number)? onUploading,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in to post.');
    }

    final waiterName = await _gate.waitingName(PendingType.postPublish);
    final waits = waiterName != null;
    final data = <String, dynamic>{
      'title': title,
      'body': body,
      'category': category.name,
      'authorId': uid,
      'authorName': authorName,
      'authorRole': authorRole,
      'status': waits ? 'pending' : 'published',
      'createdAt': FieldValue.serverTimestamp(),
    };
    if (eventDate != null) data['eventDate'] = Timestamp.fromDate(eventDate);
    if (mediaUrl != null && mediaUrl.isNotEmpty) data['mediaUrl'] = mediaUrl;

    final post = _posts.doc();
    final uploaded = <String>[];
    try {
      final names = <String>[];
      for (var i = 0; i < files.length; i++) {
        onUploading?.call(i + 1);
        final name = storedName(i, files[i].name);
        final path = PublicPost.filePath(uid, post.id, name);
        await _storage.uploadFile(file: files[i].file, storagePath: path);
        uploaded.add(path);
        names.add(name);
      }
      if (names.isNotEmpty) data['attachments'] = names;
      // A waiting post and its request are saved in one batch, so the
      // Principal can never see the request before the post exists.
      final batch = _firestore.batch()..set(post, data);
      String? requestId;
      if (waiterName != null) {
        requestId = VerificationRepository().queueInBatch(
          batch,
          type: PendingType.postPublish,
          requesterName: waiterName,
          target: post.id,
          summary: _clip('Publish the post "$title" by $authorName'),
          payload: {'postId': post.id},
        );
      }
      await batch.commit();
      if (requestId != null) {
        unawaited(announceApproval('requested', requestId));
      }
    } catch (e) {
      // Do not leave files behind for a post that was never made.
      for (final path in uploaded) {
        try {
          await _storage.deleteFile(path);
        } on AppFailure {
          // Nothing more to do; the file stays unlisted and unreadable.
        }
      }
      throw _mapError(e);
    }
    // The caller is told the post waits for approval, as before.
    if (waits) throw SentForApproval(PendingType.postPublish.senior.label);
  }

  static String _clip(String text) =>
      text.length > 300 ? text.substring(0, 300) : text;
}
