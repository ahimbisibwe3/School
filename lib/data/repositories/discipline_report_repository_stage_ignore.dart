part of 'discipline_report_repository.dart';

extension DisciplineReportRepositoryStageIgnore on DisciplineReportRepository {
  /// The report leaves the inbox for Trash, keeping its whole record with the
  /// decision on it.
  Future<void> _stageIgnore(
    WriteBatch batch,
    DisciplineReport report,
    String uid,
    String outcome,
  ) async {
    final original = _reports.doc(report.id);
    final Map<String, dynamic>? data;
    try {
      data = (await original.get()).data();
    } on FirebaseException {
      throw const UnknownFailure('Could not load the report. Try again.');
    }
    if (data == null) {
      throw const UnknownFailure('This report is no longer in the inbox.');
    }
    final label = '${report.studentName} (${report.admissionNumber}): ${report.offence}';
    TrashRepository().stage(
      batch,
      kind: TrashKind.disciplineReport,
      original: original,
      data: {
        ...data,
        'state': ReportState.ignored.name,
        'outcome': outcome,
        'decidedBy': uid,
        'decidedAt': FieldValue.serverTimestamp(),
      },
      label: label.length > 200 ? label.substring(0, 200) : label,
    );
  }

  Future<void> _commit(Future<Object?> Function() write) async {
    try {
      await write();
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
