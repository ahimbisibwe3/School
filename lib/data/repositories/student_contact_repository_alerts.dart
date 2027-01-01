part of 'student_contact_repository.dart';

extension StudentContactRepositoryAlerts on StudentContactRepository {
  Future<String> _myName(String uid) async {
    try {
      final data = (await _firestore.collection('staff').doc(uid).get()).data();
      final name = data?['name'];
      return name is String && name.isNotEmpty ? name : 'Staff';
    } on FirebaseException {
      return 'Staff';
    }
  }

  /// Newest first; what the other office changed for this office to see.
  Stream<List<OfficeAlert>> watchAlertsFor(Office office) => _alerts
      .where('toOffice', isEqualTo: office.name)
      .snapshots()
      .map(
        (snap) => snap.docs.map(OfficeAlert.fromFirestore).toList()
          ..sort((a, b) => b.at.compareTo(a.at)),
      );

  /// How many alerts for [office] have not been opened.
  Stream<int> unreadFor(Office office) => watchAlertsFor(office)
      .map((alerts) => alerts.where((a) => !a.seen).length);

  Future<void> markSeen(String alertId) async {
    await ConnectivityGuard.requireOnline();
    try {
      await _alerts.doc(alertId).update({'seen': true});
    } on FirebaseException {
      throw const FeeFailure('Could not mark it seen. Try again.');
    }
  }
}
