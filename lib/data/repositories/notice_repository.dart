import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/notice.dart';
import '../services/connectivity_guard.dart';

part 'notice_repository_notices.dart';

/// Notices: read own only; send limited by kind (rules); Worker sends others.
class NoticeRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  NoticeRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// How many of the newest notices are shown.
  static const int maxShown = 50;

  /// Own newest notices, live.
  Stream<List<Notice>> watchMine() {
    final uid = _uid;
    if (uid == null) return Stream.value(const <Notice>[]);
    return _notices
        .where('toUid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(maxShown)
        .snapshots()
        .map(
          (snap) => [
            for (final d in snap.docs) Notice.fromMap(d.id, d.data()),
          ],
        );
  }

  /// New notice document, for batching with the change.
  static Map<String, dynamic> build({
    required String toUid,
    required NoticeKind kind,
    required String title,
    required String body,
    required String fromUid,
    required String fromName,
    bool sensitive = false,
    ({String type, String id})? ref,
  }) =>
      {
        'toUid': toUid,
        'kind': kind.wire,
        'title': title.trim(),
        'body': body.trim(),
        'fromUid': fromUid,
        'fromName': fromName,
        'sensitive': sensitive,
        'createdAt': FieldValue.serverTimestamp(),
        'readAt': null,
        if (ref != null) 'ref': {'type': ref.type, 'id': ref.id},
      };

  /// Sends one notice; [kind] must be allowed for the sender.
  Future<void> send({
    required String toUid,
    required NoticeKind kind,
    required String title,
    required String body,
    required String fromName,
    ({String type, String id})? ref,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _uid;
    if (uid == null) throw const UnknownFailure('Sign in to send a notice.');
    try {
      await _notices.add(
        build(
          toUid: toUid,
          kind: kind,
          title: title,
          body: body,
          fromUid: uid,
          fromName: fromName,
          ref: ref,
        ),
      );
    } catch (e) {
      throw UnknownFailure(e.toString());
    }
  }
}
