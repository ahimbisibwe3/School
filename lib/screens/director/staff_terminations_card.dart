import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/staff_account.dart';
import '../../data/models/staff_termination.dart';
import '../../data/models/termination.dart';
import '../../data/repositories/principal_action_repository.dart';
import '../../data/repositories/staff_termination_repository.dart';
import '../../data/services/access_cleanup.dart';
import '../../widgets/common/confirm_identity.dart';
import 'tell_directors.dart';

/// Terminations waiting for every Director's approval: the Registrar and the
/// Bursar, or (with [forDirectors]) a Director. Every Director approves; the
/// Leading Director then completes it or cancels it.
class StaffTerminationsCard extends StatefulWidget {
  /// Used to show names.
  final List<StaffAccount> people;
  final StaffAccount? me;
  final bool leading;
  final bool forDirectors;

  const StaffTerminationsCard({
    super.key,
    required this.people,
    required this.me,
    required this.leading,
    required this.forDirectors,
  });

  @override
  State<StaffTerminationsCard> createState() => _StaffTerminationsCardState();
}

class _StaffTerminationsCardState extends State<StaffTerminationsCard> {
  final _actions = StaffTerminationRepository();
  late final _open = _actions.watchOpen();
  late final _roster = PrincipalActionRepository().watchRoster();
  bool _busy = false;

  Future<void> _run(Future<String> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    String message;
    try {
      message = await action();
    } on AppFailure catch (e) {
      message = e.message;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (mounted) setState(() => _busy = false);
  }

  Future<bool> _confirm(String question) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(question),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Yes'),
            ),
          ],
        ),
      ) ??
      false;

  String _name(StaffTermination p) {
    for (final s in widget.people) {
      if (s.id == p.staffUid) return s.name;
    }
    return 'this person';
  }

  Future<void> _execute(StaffTermination p) async {
    if (!await _confirm('Terminate ${_name(p)}? This cannot be undone.')) {
      return;
    }
    if (!mounted || !await confirmIdentity(context)) return;
    await _run(() async {
      await _actions.execute(p);
      unawaited(AccessCleanup.cancel(p.staffUid));
      await tellDirectors('staffterm_executed', p.id);
      return '${_name(p)} has been terminated.';
    });
  }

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
                        Wrap(
                          spacing: 8,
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
