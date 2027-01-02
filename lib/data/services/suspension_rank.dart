import 'package:cloud_firestore/cloud_firestore.dart';

/// The rank a suspension is recorded with, so that nobody lower can lift it
/// (the rules check it): 3 Leading Director, 2 Principal or Deputy, 1 others.
Future<int> suspensionRank(FirebaseFirestore firestore, String uid) async {
  final me = await firestore.collection('staff').doc(uid).get();
  return switch (me.data()?['role']) {
    'director' => 3,
    'principal' || 'deputyPrincipal' => 2,
    _ => 1,
  };
}
