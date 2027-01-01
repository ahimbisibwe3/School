part of 'director_report_repository.dart';

extension DirectorReportRepositoryFuture on DirectorReportRepository {
  Future<T> _guard<T>(Future<T> Function() action) async {
    await ConnectivityGuard.requireOnline();
    try {
      return await action();
    } on AppFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw StaffManagementFailure(
        e.code == 'permission-denied'
            ? 'You are not allowed to do that.'
            : 'Could not reach the school server. Please try again.',
      );
    }
  }
}
