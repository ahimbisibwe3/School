// ignore_for_file: invalid_use_of_protected_member
part of 'circular_balances_screen.dart';

extension _CircularBalancesActions on _CircularBalancesScreenState {
  Future<void> _edit(BalanceRow r) async {
    final balance = await showBalanceDialog(context, widget.semester, r);
    if (balance == null || !mounted) return;
    await _work(() => _repository.saveBalance(balance));
  }

  Future<void> _tickAll(List<CarriedBalance> unset) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tick all: nothing behind?'),
        content: Text(
          '${unset.length} students with nothing saved yet will be marked '
          '"no tuition behind" and "no requirements behind". Balances you '
          'already entered stay as they are.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tick all'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    await _work(() => _repository.saveBalances(unset));
  }

  Future<void> _work(Future<void> Function() action) async {
    setState(() => _busy = true);
    await circularAction(context, action);
    if (mounted) setState(() => _busy = false);
  }
}
