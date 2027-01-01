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
}
