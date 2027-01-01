part of 'circular_repository.dart';

/// Giving a student his own circular, and correcting it afterwards.
extension CircularIssuing on CircularRepository {
  Stream<Map<String, CircularIssue>> _watchIssued(String semester) => _firestore
      .collection('circular_issued')
      .where('semester', isEqualTo: semester)
      .snapshots()
      .map(
        (snap) => {
          for (final d in snap.docs)
            d.data()['paymentNumber'] as String: _parseIssue(d.data()),
        },
      );

  CircularIssue _parseIssue(Map<String, dynamic> data) => CircularIssue.fromMap(
        data,
        issuedAt: (data['issuedAt'] as Timestamp?)?.toDate(),
      );

  Future<void> _issue(CircularIssue issue) async {
    _check(issue.problems);
    await CircularRepository._gate.hold(
      PendingType.circularIssue,
      target: issue.id,
      summary: 'Give ${issue.paymentNumber} the ${issue.semester} circular',
      payload: issue.toMap,
    );
    await _run(() async {
      final parent = await _circular(issue.semester).get();
      if (!parent.exists || parent.data()!['status'] != 'published') {
        throw const CircularFailure('Publish the circular before giving it out.');
      }
      final ref = _firestore.collection('circular_issued').doc(issue.id);
      if ((await ref.get()).exists) {
        throw const CircularFailure(
          'This student already has his circular. Correct it instead.',
        );
      }
      await ref.set({
        ...issue.toMap(),
        'issuedAt': FieldValue.serverTimestamp(),
        ..._stamp(),
      });
    });
  }

  Future<void> _correct(CircularIssue next, String reason) async {
    if (reason.trim().isEmpty) {
      throw const CircularFailure('Say what was wrong, so it is on record.');
    }
    await CircularRepository._gate.hold(
      PendingType.circularCorrect,
      target: next.id,
      summary: 'Correct the ${next.semester} circular of ${next.paymentNumber}: '
          '${reason.trim()}',
      payload: () => {'issue': next.toMap(), 'reason': reason.trim()},
    );
    await _run(() async {
      final ref = _firestore.collection('circular_issued').doc(next.id);
      final doc = await ref.get();
      if (!doc.exists) {
        throw const CircularFailure('This student has not been given a circular.');
      }
      final fixed = _parseIssue(doc.data()!).correctedWith(
        next,
        reason: reason,
        by: _uid,
        at: DateTime.now(),
      );
      _check(fixed.problems);
      // A whole document, so the other kind's field is dropped.
      await ref.set({
        ...fixed.toMap(),
        'issuedAt': doc.data()!['issuedAt'],
        ..._stamp(),
      });
    });
  }
}
