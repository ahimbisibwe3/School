part of 'notice_repository.dart';

extension NoticeRepositoryNotices on NoticeRepository {
  CollectionReference<Map<String, dynamic>> get _notices =>
      _firestore.collection('notices');

  String? get _uid => _auth.currentUser?.uid;

  Future<void> markRead(String id) async {
    try {
      await _notices.doc(id).update({'readAt': FieldValue.serverTimestamp()});
    } catch (e) {
      throw UnknownFailure(e.toString());
    }
  }

  /// Marks every notice in [unread] read, in one batch.
  Future<void> markAllRead(Iterable<Notice> unread) async {
    final pending = unread.where((n) => !n.isRead).toList();
    if (pending.isEmpty) return;
    try {
      final batch = _firestore.batch();
      for (final n in pending) {
        batch.update(_notices.doc(n.id), {
          'readAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (e) {
      throw UnknownFailure(e.toString());
    }
  }
}
