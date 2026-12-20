part of 'deputy_request_executor.dart';

extension DeputyRequestGroups on DeputyRequestExecutor {
  Future<void> _applyStaff(PendingType type, Map<String, dynamic> p) async {
    String text(String key) => p[key] as String;
    List<StaffRole> roles() => [
          for (final id in p['roles'] as List)
            StaffRole.values.firstWhere((r) => r.id == id),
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
      case PendingType.positionAdd:
        await StaffPositionRepository().addPosition(text('title'));
      case PendingType.positionRemove:
        await StaffPositionRepository()
            .removePosition(text('id'), text('title'));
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
        if (p['addToList'] == true) {
          try {
            await StaffPositionRepository().addPosition(text('position'));
          } on AppFailure {
            // Already listed: the approval stands.
          }
        }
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
      case PendingType.tutorReject:
        await TutorRepository().rejectTutor(text('tutorId'));
      case PendingType.tutorHoldFiles:
        await AccountExitRepository().holdFiles(await tutor());
      case PendingType.tutorClear:
        await AccountExitRepository().clearTutor(await tutor());
      default:
        throw const UnknownFailure('This request cannot be approved here.');
    }
  }

  Future<void> _applySchool(PendingType type, Map<String, dynamic> p) async {
    String text(String key) => p[key] as String;

    switch (type) {
      case PendingType.postReview:
        await PublicPostRepository().moderate(
          text('postId'),
          PostStatus.values.byName(text('status')),
        );
      case PendingType.postPublish:
        await PublicPostRepository().publishPending(text('postId'));
      case PendingType.postRemove:
        final me = await _me();
        await PublicPostHistoryRepository().removeById(
          postId: text('postId'),
          authorId: text('authorId'),
          postTitle: text('title'),
          adminName: me.name,
          reason: text('reason'),
        );
      case PendingType.registrationSwitch:
        await RegistrationRepository().setOpen(p['open'] == true);
      case PendingType.reportRelease:
        final me = await _me();
        final reports = DirectorReportRepository();
        await reports.release(
          type: DirectorReportType.values.byName(text('type')),
          period: text('period'),
          title: text('title'),
          note: text('note'),
          figures: Map<String, dynamic>.from(p['figures'] as Map),
          releasedByName: me.name,
          releasedByRole: me.role.name,
          existing: await reports.watchAll().first,
          // The Deputy prepared it; the Principal's approval verifies it.
          // A request queued before the stamps existed names no preparer.
          preparedBy: p['preparedByUid'] == null
              ? null
              : ReportStamp.of(
                  uid: text('preparedByUid'),
                  name: text('preparedByName'),
                  role: text('preparedByRole'),
                ),
        );
      default:
        throw const UnknownFailure('This request cannot be approved here.');
    }
  }
}
