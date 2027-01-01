import '../../data/services/approval_announcer.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/common/confirm_identity.dart';
import 'package:provider/provider.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/notice.dart';
import '../../data/models/pending_action.dart';
import '../../data/models/public_post.dart';
import '../../data/repositories/public_post_repository.dart';
import '../../data/repositories/notice_repository.dart';
import '../../data/repositories/verification_repository.dart';
import '../../data/services/pending_action_executor.dart';
import '../../providers/auth_provider.dart';
import '../public/public_post_widgets.dart';
import 'reject_dialog.dart';

part 'pending_action_card_action.dart';

/// One proposal, with everything it would write.
class PendingActionCard extends StatefulWidget {
  final PendingAction action;

  /// True for the senior, who approves or rejects.
  final bool canDecide;

  const PendingActionCard({
    super.key,
    required this.action,
    required this.canDecide,
  });

  @override
  State<PendingActionCard> createState() => _PendingActionCardState();
}

class _PendingActionCardState extends State<PendingActionCard> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final when = action.createdAt == null
        ? ''
        : ' · ${formatPostDate(action.createdAt)}';
    return Card(
      child: ExpansionTile(
        title: Text(action.summary),
        subtitle: Text(
          '${action.type?.label ?? 'Unknown request'} · '
          '${widget.canDecide ? action.requestedByName : action.status.label}'
          '$when'
          '${action.reason.isEmpty ? '' : '\nReason: ${action.reason}'}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(describePayload(action.payload).join('\n')),
          if (widget.canDecide)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _busy ? null : _reject,
                  child: const Text('Reject'),
                ),
                FilledButton(
                  onPressed: _busy || !action.canApprove
                      ? null
                      : () => _decide(PendingStatus.approved, ''),
                  child: Text(_busy ? 'Saving...' : 'Approve'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
