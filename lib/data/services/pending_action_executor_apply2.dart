part of 'pending_action_executor.dart';

extension PendingActionExecutorApply77 on PendingActionExecutor {
  Future<void> _apply(
    PendingType type,
    Map<String, dynamic> p,
    String actionId,
  ) {
    return _applyClassroom(type, p) ??
        _applyUhpab(type, p) ??
        _applyIntakeStudent(type, p) ??
        _applyTutorFee(type, p, actionId) ??
        _applyCircular(type, p) ??
        _applyDelegated(type, p) ??
        // Everything the Deputy proposes.
        DeputyRequestExecutor().apply(type, p);
  }
}
