import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/suggestion.dart';

/// The suggestion box as the person written to sees it. Reads only: the
/// Worker saves replies and status, and the rules show each person just their
/// own (the Registrar's desk is shared with an assistant).
class SuggestionRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  SuggestionRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _suggestions =>
      _firestore.collection('suggestions');

  /// [toRole] is registrar, principal, deputyPrincipal or tutor.
  Stream<List<Suggestion>> watchInbox(String toRole) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(const <Suggestion>[]);
    final Query<Map<String, dynamic>> query = toRole == 'registrar'
        ? _suggestions.where('toRole', isEqualTo: 'registrar')
        : _suggestions
            .where('toUid', isEqualTo: uid)
            .where('toRole', isEqualTo: toRole);
    return query.snapshots().map((snap) {
      final list = [
        for (final d in snap.docs)
          if (d.data()['status'] != 'withdrawn') Suggestion.fromMap(d.id, d.data()),
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<Suggestion?> watchOne(String id) =>
      _suggestions.doc(id).snapshots().map((s) {
        final data = s.data();
        return data == null ? null : Suggestion.fromMap(s.id, data);
      });

  Stream<List<SuggestionReply>> watchReplies(String id) => _suggestions
          .doc(id)
          .collection('replies')
          .snapshots()
          .map((snap) {
        final list = [
          for (final d in snap.docs) SuggestionReply.fromMap(d.id, d.data()),
        ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        return list;
      });
}
