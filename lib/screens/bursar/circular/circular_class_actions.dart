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

  /// Adds the new-student items saved on this class setup to the block, so
  /// they are printed, ticked off and carried forward like the rest.
  Future<void> _addNewStudentItems() async {
    final type = _type;
    if (type == null) return;
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    setState(() => _busy = true);
    try {
      final setup = await FeeRepository().savedClassSetup(type, 1, 1);
      if (!mounted) return;
      final have = {for (final p in _draft.requirements) p.id};
      final add = [
        for (final r in setup?.newStudentItems ?? const [])
          if (!have.contains(r.id)) DraftPair(r.name, r.quantity, r.id),
      ];
      if (add.isEmpty) {
        say('There are no more new-student items to add.');
      } else if (_draft.requirements.length + add.length > 40) {
        say('A circular class holds at most 40 requirements.');
      } else {
        _draft.requirements.addAll(add);
      }
    } on AppFailure catch (e) {
      say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
