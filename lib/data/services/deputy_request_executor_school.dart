part of 'deputy_request_executor.dart';

extension DeputyRequestSchool on DeputyRequestExecutor {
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
          type: text('type'),
          typeName: p['typeName'] as String? ?? '',
          period: text('period'),
          from: p['from'] as String?,
          to: p['to'] as String?,
          adjusted: [for (final a in p['adjusted'] as List? ?? const []) '$a'],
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
