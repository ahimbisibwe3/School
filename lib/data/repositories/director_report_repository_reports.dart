part of 'director_report_repository.dart';

extension DirectorReportRepositoryReports on DirectorReportRepository {
  CollectionReference<Map<String, dynamic>> get _reports =>
      _firestore.collection('directorReports');

  /// Every released version, newest release first.
  Stream<List<DirectorReport>> watchAll() => _reports
      .orderBy('releasedAt', descending: true)
      .snapshots()
      .map((s) => [
            for (final d in s.docs) DirectorReport.fromMap(d.id, d.data()),
          ]);

  /// Releases [figures] and [note] as the next version of the report for
  /// [period]. [existing] is every version already released.
  Future<void> release({
    required String type,
    String typeName = '',
    required String period,
    String? from,
    String? to,
    List<String> adjusted = const [],
    required String title,
    required String note,
    required Map<String, dynamic> figures,
    required String releasedByName,
    required String releasedByRole,
    required List<DirectorReport> existing,
    // Only when the Principal carries out the Deputy's release after
    // approving it: who prepared it. Otherwise the releaser prepared it.
    ReportStamp? preparedBy,
  }) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.reportRelease,
      target: '$type-$period',
      summary: () async => 'Release "$title" to the Directors',
      payload: () => {
        'type': type,
        'typeName': typeName,
        'period': period,
        'from': from,
        'to': to,
        'adjusted': adjusted,
        'title': title,
        'note': note,
        'figures': figures,
        // The Principal carries it out, so the Deputy is named here.
        'preparedByUid': _auth.currentUser?.uid,
        'preparedByName': releasedByName,
        'preparedByRole': releasedByRole,
      },
    );
    await _guard(() async {
        final uid = _auth.currentUser?.uid;
        if (uid == null) {
          throw const UnauthorizedActionFailure('Please sign in again.');
        }
        final versions = [
          for (final r in existing)
            if (r.type == type && r.period == period) r.version,
        ];
        final next = versions.isEmpty
            ? 1
            : versions.reduce((a, b) => a > b ? a : b) + 1;
        final id = DirectorReport.idFor(type, period, next);
        final prepared = preparedBy ??
            ReportStamp.of(
              uid: uid,
              name: releasedByName,
              role: releasedByRole,
            );
        // Approving someone else's release verifies it.
        final verified = prepared.uid == uid
            ? null
            : ReportStamp.of(
                uid: uid,
                name: releasedByName,
                role: releasedByRole,
              );
        await _reports.doc(id).set({
          'type': type,
          if (typeName.isNotEmpty) 'typeName': typeName,
          'period': period,
          if (from != null) 'from': from,
          if (to != null) 'to': to,
          if (adjusted.isNotEmpty) 'adjusted': adjusted,
          'version': next,
          'supersedes':
              next == 1 ? '' : DirectorReport.idFor(type, period, next - 1),
          'title': title,
          'note': note,
          'figures': figures,
          'releasedBy': uid,
          'releasedByName': releasedByName,
          'releasedByRole': releasedByRole,
          'releasedAt': FieldValue.serverTimestamp(),
          'preparedBy': prepared.toWrite({'type': 'typed'}),
          if (verified != null) 'verifiedBy': verified.toWrite({'mark': 'verified'}),
        });
      });
  }
}
