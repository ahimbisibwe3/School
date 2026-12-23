part of 'discipline_report_repository.dart';

extension DisciplineReportRepositoryDecideById on DisciplineReportRepository {
  Future<void> _decideById(
    String reportId, {
    required bool verify,
    required String outcome,
    required String registrarName,
  }) async {
    final Map<String, dynamic>? data;
    try {
      data = (await _reports.doc(reportId).get()).data();
    } on FirebaseException {
      throw const UnknownFailure('Could not load the report. Try again.');
    }
    if (data == null || data['state'] != ReportState.pending.name) {
      throw const UnknownFailure('This report is no longer waiting.');
    }
    await decide(
      DisciplineReport.fromMap(reportId, data),
      verify: verify,
      outcome: outcome,
      registrarName: registrarName,
    );
  }

  void _stageVerify(
    WriteBatch batch,
    DisciplineReport report,
    String uid,
    String outcome,
  ) {
    final stamp = {
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final item = report.toCase();
    batch
      ..update(_reports.doc(report.id), {
        'state': ReportState.verified.name,
        'outcome': outcome,
        'decidedBy': uid,
        'decidedAt': FieldValue.serverTimestamp(),
      })
      ..set(_firestore.collection('discipline_cases').doc(item.id), {
        'admissionNumber': item.admissionNumber,
        ...item.toStudentMap(),
        'visible': item.visible,
        ...stamp,
      })
      ..set(
        _firestore
            .collection('student_discipline')
            .doc(AdmissionNumber.bioKey(item.admissionNumber)),
        {
          'admissionNumber': item.admissionNumber,
          'cases': {item.id: item.toStudentMap()},
          ...stamp,
        },
        SetOptions(
          mergeFields: [
            'admissionNumber',
            FieldPath(['cases', item.id]),
            'updatedBy',
            'updatedAt',
          ],
        ),
      );
  }
}
