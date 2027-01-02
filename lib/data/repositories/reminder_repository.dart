import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/reminder.dart';

/// The signed-in person's reminders; the rules let nobody else read them. The
/// Worker sends the notification at `notifyAt` and then clears it.
class ReminderRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ReminderRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _all =>
      _firestore.collection('reminders');

  /// Newest last. Sorted here, so no index is needed.
  Stream<List<Reminder>> watchMine() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(const <Reminder>[]);
    return _all.where('uid', isEqualTo: uid).snapshots().map(
          (snap) => [
            for (final d in snap.docs) Reminder.fromMap(d.id, d.data()),
          ]..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
        );
  }

  Future<void> add(String text, DateTime? remindAt) {
    final uid = _auth.currentUser!.uid;
    final at = remindAt == null ? null : Timestamp.fromDate(remindAt);
    return _all.add({
      'uid': uid,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
      'remindAt': at,
      'notifyAt': at,
    });
  }

  /// Done: it is gone for good.
  Future<void> done(String id) => _all.doc(id).delete();
}
