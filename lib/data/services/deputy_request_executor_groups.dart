part of 'deputy_request_executor.dart';

extension DeputyRequestGroups on DeputyRequestExecutor {
  Future<void> _applyStaff(PendingType type, Map<String, dynamic> p) async {
    String text(String key) => p[key] as String;
    List<StaffRole> roles() => [
          // Unknown ids (the retired publisher role) are dropped.
          for (final id in p['roles'] as List) ?StaffRole.fromId(id as String),
        ];

    switch (type) {
      case PendingType.staffStatus:
        final status = StaffStatus.values.byName(text('status'));
        await StaffRepository()
            .setStatus(staffId: text('staffId'), status: status);
        if (status == StaffStatus.suspended) {
          unawaited(AccessCleanup.cancel(text('staffId')));
        }
      case PendingType.staffDetails:
        await StaffRepository().updateDetails(
          staffId: text('staffId'),
          name: text('name'),
          position: p['position'] as String?,
        );
      case PendingType.staffRoles:
        await StaffRepository()
            .setRoles(staffId: text('staffId'), roles: roles());
      case PendingType.staffClear:
        await AccountExitRepository().clearStaff(text('staffId'));
      case PendingType.applicationApprove:
        await StaffApplicationRepository().approve(
          application: StaffApplication(
            id: text('id'),
            name: text('name'),
            email: text('email'),
            phone: text('phone'),
            position: text('position'),
            verified: p['verified'] == true,
          ),
          position: text('position'),
          roles: roles(),
        );
      case PendingType.applicationReject:
        await StaffApplicationRepository().reject(text('id'), text('reason'));
      default:
        throw const UnknownFailure('This request cannot be approved here.');
    }
  }

  Future<void> _applyTutor(PendingType type, Map<String, dynamic> p) async {
    String text(String key) => p[key] as String;
    Future<TutorAccount> tutor() async {
      final found = await TutorRepository().getTutorById(text('tutorId'));
      if (found == null) {
        throw const UnknownFailure('This tutor record no longer exists.');
      }
      return found;
    }

    switch (type) {
      case PendingType.tutorStatus:
        final status = AccountStatus.values.byName(text('status'));
        await TutorRepository()
            .updateTutorStatus(tutorId: text('tutorId'), status: status);
        if (status != AccountStatus.active) {
          unawaited(AccessCleanup.cancel(text('tutorId')));
        }
      case PendingType.tutorHoldFiles:
        await AccountExitRepository().holdFiles(await tutor());
      case PendingType.tutorClear:
        await AccountExitRepository().clearTutor(await tutor());
      default:
        throw const UnknownFailure('This request cannot be approved here.');
    }
  }
}
