part of 'fee_repository.dart';

extension FeeInternals on FeeRepository {
  Map<String, dynamic> _tuitionChange(int from, int to, String reason) => {
        'from': from,
        'to': to,
        'reason': reason,
        'recordedBy': _uid,
        'createdAt': FieldValue.serverTimestamp(),
      };

  Map<String, dynamic> _stamp() => {
        'updatedBy': _uid,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Future<void> _run(Future<void> Function() action) async {
    await ConnectivityGuard.requireOnline();
    try {
      await action();
    } on AppFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw FeeFailure(
        e.code == 'permission-denied'
            ? 'You do not have permission to change fee records.'
            : 'Could not save. Check your connection and try again.',
      );
    }
  }
}
