// ignore_for_file: invalid_use_of_protected_member
part of 'circular_class_screen.dart';

extension _CircularClassActions on _CircularClassScreenState {
  Future<void> _save() async {
    final type = _type, year = _year, semester = _semester;
    final messenger = ScaffoldMessenger.of(context);
    if (type == null || year == null || semester == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Choose the program, year and semester.')),
      );
      return;
    }
    final block = _draft.build(type, year, semester);
    final clash =
        _isNew && widget.args.all.any((b) => b.classKey == block.classKey);
    final problems = [
      if (clash) 'This class already has a block in this circular.',
      ..._draft.textProblems,
    ];
    if (problems.isNotEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(problems.join(' '))));
      return;
    }
    setState(() => _busy = true);
    final saved = await circularAction(
      context,
      () => _repository.saveClass(widget.args.semester, block),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved) Navigator.of(context).maybePop();
  }

  Future<void> _delete() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this class?'),
        content: const Text(
          'Its fee lines, plan and requirements are deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final key = widget.args.block!.classKey;
    final done = await circularAction(
      context,
      () => _repository.deleteClass(widget.args.semester, key),
      done: 'Removed.',
    );
    if (done && mounted) Navigator.of(context).maybePop();
  }
}
