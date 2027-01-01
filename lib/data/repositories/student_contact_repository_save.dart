part of 'student_contact_repository.dart';

extension StudentContactRepositorySave on StudentContactRepository {
  /// Saves [next] for [key] as [office] and tells the other office what
  /// changed. Does nothing if nothing changed.
  Future<void> save(
    String key,
    StudentContact next, {
    required Office office,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final values = next.trimmed();
    await StudentContactRepository._gate.hold(
      office == Office.bursar
          ? PendingType.studentContactBursar
          : PendingType.studentContactRegistrar,
      target: 'student_contacts/$key',
      summary: 'Edit contact details ($key)',
      payload: () => {
        'key': key,
        'office': office.name,
        'values': values.toMap(),
      },
    );
    try {
      final before = await load(key);
      final changes = values.changesFrom(before);
      if (changes.isEmpty) return;
      final summary = changes.join('; ');
      final name = await _myName(uid);
      final batch = _firestore.batch()
        ..set(_contacts.doc(key), {
          ...values.toMap(),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        })
        ..set(_alerts.doc(), {
          'fromOffice': office.name,
          'toOffice': office.other.name,
          'key': key,
          'summary': summary.length > 300 ? summary.substring(0, 300) : summary,
          'by': uid,
          'byName': name,
          'at': FieldValue.serverTimestamp(),
          'seen': false,
        });
      await batch.commit();
    } on FirebaseException {
      throw const FeeFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
