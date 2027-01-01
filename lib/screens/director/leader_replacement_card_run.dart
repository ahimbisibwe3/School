// ignore_for_file: invalid_use_of_protected_member
part of 'leader_replacement_card.dart';

extension _LeaderReplacementCardStateRun on _LeaderReplacementCardState {
  Future<void> _run(Future<void> Function() action, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    var message = done;
    try {
      await action();
    } on AppFailure catch (e) {
      message = e.message;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _confirmThen(
    String question,
    Future<void> Function() action,
    String done,
  ) async {
    if (!await confirmAction(context, question) || !mounted) return;
    await _run(action, done);
  }

  Future<void> _propose(String leaderUid, List<StaffAccount> candidates) async {
    final choice = await showDialog<(String, String)>(
      context: context,
      builder: (_) => ProposeLeaderDialog(candidates: candidates),
    );
    if (choice == null || !mounted) return;
    await _run(
      () async {
        final id = await _repository.proposeReplacement(
          leaderUid: leaderUid,
          candidateUid: choice.$1,
          note: choice.$2,
        );
        await tellDirectors('replacement_proposed', id);
      },
      'Sent to the other Directors for approval.',
    );
  }
}
