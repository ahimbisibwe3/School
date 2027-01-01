part of 'discipline_report_repository.dart';

extension DisciplineReportRepositoryFirestore on DisciplineReportRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _reports =>
      _firestore.collection('discipline_reports');

  String get _uid {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  Stream<List<DisciplineReport>> _watch(Query<Map<String, dynamic>> query) =>
      query.snapshots().map((found) => DisciplineReport.sorted([
            for (final d in found.docs)
              DisciplineReport.fromMap(d.id, d.data()),
          ]));

  /// The signed-in person's own reports.
  Stream<List<DisciplineReport>> watchMine() =>
      _watch(_reports.where('reportedBy', isEqualTo: _uid));

  /// The Registrar's inbox.
  Stream<List<DisciplineReport>> watchPending() =>
      _watch(_reports.where('state', isEqualTo: ReportState.pending.name));

  /// [role] is the stored staff role, or 'tutor'.
  /// Returns the new report's id, so the Registrar can be told about it.
  Future<String> submit({
    required String admissionNumber,
    required String studentName,
    required String date,
    required String offence,
    required String action,
    required String name,
    required String role,
  }) async {
    final ref = _reports.doc();
    await _commit(() => ref.set({
            'admissionNumber': admissionNumber,
            'studentName': studentName,
            'date': date,
            'offence': offence,
            'action': action,
            'reportedBy': _uid,
            'reportedByName': name,
            'reportedByRole': role,
            'createdAt': FieldValue.serverTimestamp(),
            'state': ReportState.pending.name,
            'outcome': '',
            'decidedBy': null,
            'decidedAt': null,
          }));
    return ref.id;
  }

  /// Verifies a report that is still waiting, as it is now: used when the
  /// Registrar approves an assistant's request.
  Future<void> verifyById(
    String reportId, {
    required String outcome,
    required String registrarName,
  }) =>
      _decideById(
        reportId,
        verify: true,
        outcome: outcome,
        registrarName: registrarName,
      );

  /// Ignores a report that is still waiting, as it is now: used when the
  /// Registrar approves an assistant's request.
  Future<void> ignoreById(
    String reportId, {
    required String outcome,
    required String registrarName,
  }) =>
      _decideById(
        reportId,
        verify: false,
        outcome: outcome,
        registrarName: registrarName,
      );
}
