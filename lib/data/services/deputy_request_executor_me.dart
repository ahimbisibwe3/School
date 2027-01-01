part of 'deputy_request_executor.dart';

extension DeputyRequestExecutorMe on DeputyRequestExecutor {
  Future<StaffAccount> _me() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final me = uid == null ? null : await StaffRepository().getStaffById(uid);
    if (me == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return me;
  }
}
