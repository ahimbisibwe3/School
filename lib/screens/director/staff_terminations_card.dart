import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/staff_account.dart';
import '../../data/models/staff_termination.dart';
import '../../data/repositories/principal_action_repository.dart';
import '../../data/repositories/staff_termination_repository.dart';
import '../../data/services/access_cleanup.dart';
import '../../widgets/common/confirm_identity.dart';
import 'tell_directors.dart';
import '../../widgets/common/action_stack.dart';

part 'staff_terminations_card_widgets.dart';
part 'staff_terminations_card_run.dart';

class _StaffTerminationsCardState extends State<StaffTerminationsCard> {
  final _actions = StaffTerminationRepository();
  late final _open = _actions.watchOpen();
  late final _roster = PrincipalActionRepository().watchRoster();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StaffTermination>>(
      stream: _open,
      builder: (context, open) => StreamBuilder<List<String>>(
        stream: _roster,
        builder: (context, roster) {
          final shown = [
            for (final p in open.data ?? const <StaffTermination>[])
              if (p.isDirector == widget.forDirectors) p,
          ];
          if (shown.isEmpty || !roster.hasData) return const SizedBox.shrink();
          final me = widget.me;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final p in shown)
                Card(
                  margin: const EdgeInsets.all(12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Termination of ${_name(p)} waiting for approval',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text('Reason: ${p.reason.label}'),
                        if (p.note.isNotEmpty) Text('Note: ${p.note}'),
                        Text('Approved: ${p.approvedBy(roster.data!)} of '
                            '${p.voters(roster.data!).length} Directors'),
                        const SizedBox(height: 8),
                        ActionStack(
                          children: [
                            if (me != null &&
                                me.id != p.staffUid &&
                                !p.approvals.contains(me.id))
                              ElevatedButton(
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        if (!await _confirm(
                                            'Approve this termination?')) {
                                          return;
                                        }
                                        if (!context.mounted ||
                                            !await confirmIdentity(context)) {
                                          return;
                                        }
                                        await _run(() async {
                                          await _actions.approve(p.id);
                                          await tellDirectors('staffterm_approved', p.id);
                                          return 'Your approval is recorded.';
                                        });
                                      },
                                child: const Text('Approve'),
                              ),
                            if (widget.leading && p.isUnanimous(roster.data!))
                              ElevatedButton(
                                onPressed: _busy ? null : () => _execute(p),
                                child: const Text('Terminate now'),
                              ),
                            if (widget.leading)
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _run(() async {
                                          await _actions.cancel(p.id);
                                          await tellDirectors('staffterm_cancelled', p.id);
                                          return 'Cancelled.';
                                        }),
                                child: const Text('Cancel'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
