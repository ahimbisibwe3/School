// ignore_for_file: invalid_use_of_protected_member
part of 'pending_action_card.dart';

extension _PendingActionCardStateAction on _PendingActionCardState {
  PendingAction get action => widget.action;

  Future<void> _reject() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const RejectDialog(),
    );
    if (reason != null && mounted) {
      await _decide(PendingStatus.rejected, reason);
    }
  }

  Future<void> _decide(PendingStatus status, String reason) async {
    final messenger = ScaffoldMessenger.of(context);
    final name = context.read<AuthProvider>().staffAccount?.name ?? '';
    // Approving removes this card from the list while it is still working.
    final sent = action;
    // Suspending staff needs a fresh sign-in, as when done directly.
    if (status == PendingStatus.approved &&
        sent.type == PendingType.staffStatus &&
        !await confirmIdentity(context)) {
      return;
    }
    setState(() => _busy = true);
    try {
      // Applied first: if that fails the request stays waiting.
      if (status == PendingStatus.approved) {
        await PendingActionExecutor().apply(sent);
      }
      await VerificationRepository().decide(sent.id, status, reason);
      // A rejected Deputy post would otherwise sit pending for ever.
      if (status == PendingStatus.rejected &&
          sent.type == PendingType.postPublish) {
        try {
          await PublicPostRepository()
              .moderate('${sent.payload['postId']}', PostStatus.archived);
        } on AppFailure {
          // The rejection stands; the post can still be archived from the
          // review screen.
        }
      }
      // The Worker saves the notice and pushes it. If it cannot be reached,
      // the in-app notice is still saved from here.
      final announced = await announceApproval('decided', sent.id);
      try {
        final body = status == PendingStatus.approved
            ? sent.summary
            : '${sent.summary}\nReason: $reason';
        if (!announced) {
          await NoticeRepository().send(
            toUid: sent.requestedBy,
            kind: NoticeKind.verificationResult,
            title: 'Request ${status.label.toLowerCase()}',
            body: body.length > 1000 ? body.substring(0, 1000) : body,
            fromName: name,
            ref: (type: 'pending_action', id: sent.id),
          );
        }
      } on AppFailure {
        // The decision stands; the assistant still sees it in My requests.
      }
      messenger.showSnackBar(SnackBar(content: Text('${status.label}.')));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
