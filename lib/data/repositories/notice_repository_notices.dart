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

  /// Back to unread, so it stands out in the list again.
  Future<void> markUnread(String id) => _set(id, {'readAt': null});

  /// Files a notice away; it leaves the inbox but can be restored.
  Future<void> archive(String id) =>
      _set(id, {'archivedAt': FieldValue.serverTimestamp()});

  Future<void> unarchive(String id) => _set(id, {'archivedAt': null});

  /// Removes the notice for good, from the recipient's list only.
  Future<void> delete(String id) async {
    try {
      await _notices.doc(id).delete();
    } catch (e) {
      throw UnknownFailure(e.toString());
    }
  }

  /// One notice by id, for opening from a push alert; null if it is gone.
  Future<Notice?> get(String id) async {
    try {
      final snap = await _notices.doc(id).get();
      final data = snap.data();
      return data == null ? null : Notice.fromMap(snap.id, data);
    } catch (e) {
      throw UnknownFailure(e.toString());
    }
  }

  Future<void> _set(String id, Map<String, Object?> changes) async {
    try {
      await _notices.doc(id).update(changes);
    } catch (e) {
      throw UnknownFailure(e.toString());
    }
  }
}
