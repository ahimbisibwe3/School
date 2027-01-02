import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// One report of a post, question or memo.
class ContentReport {
  final String id;
  final String kind;
  final String excerpt;
  final String reason;
  final String authorName;
  final String byName;

  const ContentReport({
    required this.id,
    required this.kind,
    required this.excerpt,
    required this.reason,
    required this.authorName,
    required this.byName,
  });

  factory ContentReport.fromMap(String id, Map<String, dynamic> d) =>
      ContentReport(
        id: id,
        kind: d['kind'] as String? ?? '',
        excerpt: d['excerpt'] as String? ?? '',
        reason: d['reason'] as String? ?? '',
        authorName: d['authorName'] as String? ?? '',
        byName: d['byName'] as String? ?? '',
      );
}

/// Reports (`content_reports`) and each person's blocked memo senders
/// (`user_blocks/{uid}`).
class SafetyRepository {
  final _db = FirebaseFirestore.instance;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  static String _clip(String text, int max) =>
      text.length <= max ? text : text.substring(0, max);

  Future<void> report({
    required String kind,
    required String targetId,
    required String excerpt,
    required String reason,
    required String byName,
    String authorName = '',
  }) =>
      _db.collection('content_reports').add({
        'byUid': _uid,
        'byName': _clip(byName, 120),
        'kind': kind,
        'targetId': targetId,
        'authorName': _clip(authorName, 120),
        'excerpt': _clip(excerpt, 500),
        'reason': _clip(reason, 500),
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });

  Stream<List<ContentReport>> watchOpenReports() => _db
      .collection('content_reports')
      .where('status', isEqualTo: 'open')
      .snapshots()
      .map((s) =>
          [for (final d in s.docs) ContentReport.fromMap(d.id, d.data())]);

  Future<void> resolve(String id) => _db
      .collection('content_reports')
      .doc(id)
      .update({'status': 'resolved'});

  /// Blocked sender ids and the names to show for them.
  Stream<Map<String, String>> watchBlocked() {
    final uid = _uid;
    if (uid == null) return Stream.value(const {});
    return _db.collection('user_blocks').doc(uid).snapshots().map((s) {
      final data = s.data();
      final names = data?['names'] as Map<String, dynamic>? ?? const {};
      return {
        for (final id in (data?['uids'] as List<dynamic>? ?? const []))
          id as String: names[id] as String? ?? 'Someone',
      };
    });
  }

  Future<void> block(String senderUid, String name) =>
      _db.collection('user_blocks').doc(_uid).set({
        'uids': FieldValue.arrayUnion([senderUid]),
        'names': {senderUid: name},
      }, SetOptions(merge: true));

  Future<void> unblock(String senderUid) =>
      _db.collection('user_blocks').doc(_uid).set({
        'uids': FieldValue.arrayRemove([senderUid]),
        'names': {senderUid: FieldValue.delete()},
      }, SetOptions(merge: true));
}
