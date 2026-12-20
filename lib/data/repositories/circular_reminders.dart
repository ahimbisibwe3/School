part of 'circular_repository.dart';

/// Reminders in the middle of a semester about what is still owed.
extension CircularReminders on CircularRepository {
  Stream<Map<String, List<CircularReminder>>> _watchReminders(
    String semester,
  ) =>
      _firestore
          .collection('circular_reminders')
          .where('semester', isEqualTo: semester)
          .snapshots()
          .map((snap) {
        final byStudent = <String, List<CircularReminder>>{};
        for (final d in snap.docs) {
          final r = CircularReminder.fromMap(
            d.data(),
            sentAt: (d.data()['sentAt'] as Timestamp?)?.toDate(),
          );
          (byStudent[r.paymentNumber] ??= []).add(r);
        }
        for (final list in byStudent.values) {
          list.sort((a, b) => a.seq.compareTo(b.seq));
        }
        return byStudent;
      });

  Future<void> _sendReminders(List<CircularReminder> reminders) async {
    for (final r in reminders) {
      _check(r.problems);
    }
    if (reminders.isEmpty) return;
    final semester = reminders.first.semester;
    await CircularRepository._gate.hold(
      PendingType.circularReminder,
      target: semester,
      summary: '${reminders.length} reminder(s) on the $semester circular',
      payload: () => {'reminders': [for (final r in reminders) r.toMap()]},
    );
    await _run(() async {
      final parent = await _circular(semester).get();
      if (!parent.exists || parent.data()!['status'] != 'published') {
        throw const CircularFailure(
          'Reminders are sent after the circular is published.',
        );
      }
      // A batch holds 500 writes; stay under it.
      for (var i = 0; i < reminders.length; i += 400) {
        final batch = _firestore.batch();
        for (final r in reminders.skip(i).take(400)) {
          batch.set(_firestore.collection('circular_reminders').doc(r.id), {
            ...r.toMap(),
            'sentAt': FieldValue.serverTimestamp(),
            ..._stamp(),
          });
        }
        await batch.commit();
      }
    });
  }
}
