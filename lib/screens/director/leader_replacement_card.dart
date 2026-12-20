import 'package:material_ui/material_ui.dart';

import '../../core/constants/user_role.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/leader_replacement.dart';
import '../../data/models/staff_account.dart';
import '../../data/repositories/leadership_repository.dart';
import '../../data/repositories/principal_action_repository.dart';
import 'confirm_dialog.dart';
import 'propose_leader_dialog.dart';
import 'tell_directors.dart';

part 'leader_replacement_card_run.dart';
part 'leader_replacement_card_proposal.dart';

/// Replacing a lost Leading Director: propose, approve, complete, cancel.
class LeaderReplacementCard extends StatefulWidget {
  final StaffAccount me;

  /// Directors and the Principal, without terminated records.
  final List<StaffAccount> people;

  const LeaderReplacementCard({
    super.key,
    required this.me,
    required this.people,
  });

  @override
  State<LeaderReplacementCard> createState() => _LeaderReplacementCardState();
}

class _LeaderReplacementCardState extends State<LeaderReplacementCard> {
  final _repository = LeadershipRepository();
  late final _open = _repository.watchOpenReplacements();
  late final _roster = PrincipalActionRepository().watchRoster();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final directors = [
      for (final s in widget.people)
        if (s.role == UserRole.director) s,
    ];
    final leader = directors.where((s) => s.isLeadingDirector).firstOrNull;
    if (leader == null) return const SizedBox.shrink();
    final candidates = [
      for (final s in directors)
        if (s.isActive && s.id != leader.id) s,
    ];
    return StreamBuilder<List<LeaderReplacement>>(
      stream: _open,
      builder: (context, open) => StreamBuilder<List<String>>(
        stream: _roster,
        builder: (context, roster) {
          if (open.hasError || roster.hasError) {
            return const ListTile(
              title: Text('Could not load leadership approvals.'),
            );
          }
          if (!open.hasData || !roster.hasData) return const SizedBox.shrink();
          // A proposal about an earlier leader, or a removed Director, can no
          // longer be completed, so it is not shown.
          final current = [
            for (final p in open.data!)
              if (p.leaderUid == leader.id &&
                  candidates.any((s) => s.id == p.candidateUid))
                p,
          ];
          if (current.isEmpty) {
            if (widget.me.id == leader.id) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton(
                onPressed:
                    _busy ? null : () => _propose(leader.id, candidates),
                child: const Text('Leading Director\'s account is lost'),
              ),
            );
          }
          return Column(
            children: [
              for (final p in current)
                _proposal(
                  p,
                  roster.data!,
                  candidates.firstWhere((s) => s.id == p.candidateUid).name,
                ),
            ],
          );
        },
      ),
    );
  }
}
