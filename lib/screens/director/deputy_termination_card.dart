import 'dart:async';

import '../../widgets/common/confirm_identity.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/deputy_termination.dart';
import '../../data/models/staff_account.dart';
import '../../data/models/termination.dart';
import '../../data/repositories/deputy_action_repository.dart';
import '../../data/services/access_cleanup.dart';
import '../../widgets/staff/terminate_dialog.dart';

part 'deputy_termination_card_run.dart';

/// The Deputy on the Directors' approvals screen. The Leading Director
/// proposes a termination, every Director approves, then the Leading
/// Director completes it. No replacement is named.
class DeputyTerminationCard extends StatefulWidget {
  final StaffAccount? deputy;
  final List<String> directors;
  final StaffAccount? me;
  final bool leading;

  const DeputyTerminationCard({
    super.key,
    required this.deputy,
    required this.directors,
    required this.me,
    required this.leading,
  });

  @override
  State<DeputyTerminationCard> createState() => _DeputyTerminationCardState();
}

class _DeputyTerminationCardState extends State<DeputyTerminationCard> {
  final _actions = DeputyActionRepository();
  late final _open = _actions.watchOpen();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final deputy = widget.deputy;
    return StreamBuilder<DeputyTermination?>(
      stream: _open,
      builder: (context, open) {
        if (open.hasError) {
          return const Text('Could not load the Deputy. Try again.');
        }
        final proposal = open.data;
        final me = widget.me;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 32),
            if (deputy == null)
              const Text('There is no Deputy Principal.')
            else
              Text('Deputy: ${deputy.name}\n${deputy.email}'
                  '${deputy.isActive ? '' : '\nSuspended'}'),
            const SizedBox(height: 16),
            if (proposal != null) ...[
              const Text('Deputy termination waiting for approval'),
              Text('Reason: ${proposal.reason.label}'),
              if (proposal.note.isNotEmpty) Text('Note: ${proposal.note}'),
              Text('Approved: ${proposal.approvedBy(widget.directors)} of '
                  '${widget.directors.length} Directors'),
              const SizedBox(height: 16),
              if (me != null && !proposal.approvals.contains(me.id))
                ElevatedButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          if (!await _confirm('Approve this termination?')) {
                            return;
                          }
                          if (!context.mounted ||
                              !await confirmIdentity(context)) {
                            return;
                          }
                          await _run(() async {
                            await _actions.approve(proposal.id);
                            return 'Your approval is recorded.';
                          });
                        },
                  child: const Text('Approve'),
                ),
              if (widget.leading && proposal.isUnanimous(widget.directors))
                ElevatedButton(
                  onPressed: _busy ? null : () => _execute(proposal),
                  child: const Text('Terminate now'),
                ),
              if (widget.leading)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                            await _actions.cancel(proposal.id);
                            return 'Cancelled.';
                          }),
                  child: const Text('Cancel this termination'),
                ),
            ] else if (deputy != null && widget.leading)
              OutlinedButton(
                onPressed: _busy ? null : () => _propose(deputy),
                child: const Text('Terminate Deputy'),
              ),
          ],
        );
      },
    );
  }
}
