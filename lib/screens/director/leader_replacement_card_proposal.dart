part of 'leader_replacement_card.dart';

extension _LeaderReplacementCardStateProposal on _LeaderReplacementCardState {
  Widget _proposal(LeaderReplacement p, List<String> roster, String name) {
    final me = widget.me.id;
    final isOldLeader = me == p.leaderUid;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Proposal: $name becomes the Leading Director'),
            if (p.note.isNotEmpty) Text('Note: ${p.note}'),
            Text('Approved: ${p.approvedBy(roster)} of '
                '${p.approversIn(roster).length} Directors'),
            Wrap(
              spacing: 8,
 runSpacing: 8,
              children: [
                if (!isOldLeader && !p.approvals.contains(me))
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _confirmThen(
                              'Approve $name as the Leading Director?',
                              () async {
                                await _repository.approve(p.id);
                                await tellDirectors('replacement_approved', p.id);
                              },
                              'Your approval is recorded.',
                            ),
                    child: const Text('Approve'),
                  ),
                if (!isOldLeader && p.isApproved(roster))
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _confirmThen(
                              'Make $name the Leading Director now?',
                              () async {
                                await _repository.execute(p);
                                await tellDirectors('replacement_executed', p.id);
                              },
                              '$name is now the Leading Director.',
                            ),
                    child: const Text('Complete'),
                  ),
                if (isOldLeader || me == p.createdBy)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                              () async {
                                await _repository.cancel(p.id);
                                await tellDirectors('replacement_cancelled', p.id);
                              },
                              'Cancelled.',
                            ),
                    child: const Text('Cancel proposal'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
