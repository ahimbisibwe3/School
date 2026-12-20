part of 'deputy_request_executor.dart';

extension DeputyRequestExecutorApply on DeputyRequestExecutor {
  Future<void> apply(PendingType type, Map<String, dynamic> p) async {
    switch (type) {
      case PendingType.staffStatus:
      case PendingType.staffDetails:
      case PendingType.staffRoles:
      case PendingType.staffClear:
      case PendingType.positionAdd:
      case PendingType.positionRemove:
      case PendingType.applicationApprove:
      case PendingType.applicationReject:
        await _applyStaff(type, p);
      case PendingType.tutorStatus:
      case PendingType.tutorReject:
      case PendingType.tutorHoldFiles:
      case PendingType.tutorClear:
        await _applyTutor(type, p);
      case PendingType.postReview:
      case PendingType.postPublish:
      case PendingType.postRemove:
      case PendingType.registrationSwitch:
      case PendingType.reportRelease:
        await _applySchool(type, p);
      default:
        throw const UnknownFailure('This request cannot be approved here.');
    }
  }
}
