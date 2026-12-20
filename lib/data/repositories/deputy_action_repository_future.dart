part of 'deputy_action_repository.dart';

extension DeputyActionRepositoryFuture on DeputyActionRepository {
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
