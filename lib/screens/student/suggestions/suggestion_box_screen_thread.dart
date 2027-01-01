// ignore_for_file: invalid_use_of_protected_member
part of 'suggestion_box_screen.dart';

extension _ThreadScreenStateRefresh on _ThreadScreenState {
  Future<void> _refresh() async {
    final all = await widget.api.mySuggestions();
    final found = all.where((x) => x.id == _s.id);
    if (found.isNotEmpty && mounted) setState(() => _s = found.first);
  }

  Future<void> _withdraw() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Withdraw this message?'),
        content: const Text('The person it was written to will no longer see it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Withdraw'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.api.withdrawSuggestion(_s.id);
      if (mounted) Navigator.of(context).pop();
    } on AppFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
