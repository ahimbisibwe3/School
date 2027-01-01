part of 'pending_action_executor.dart';

extension PendingActionExecutorApply on PendingActionExecutor {
  Future<void> apply(PendingAction action) async {
    if (!action.canApprove) {
      throw const UnknownFailure(
        'This request cannot be approved here. Reject it, or update the app.',
      );
    }
    try {
      await _apply(action.type!, action.payload, action.id);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure(
        'This request could not be carried out. Reject it and ask for it to '
        'be sent again.',
      );
    }
  }
}
