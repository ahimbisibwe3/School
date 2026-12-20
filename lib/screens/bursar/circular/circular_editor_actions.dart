// ignore_for_file: invalid_use_of_protected_member
part of 'circular_editor_screen.dart';

extension _CircularEditorActions on _CircularEditorScreenState {
  Future<void> _work(Future<bool> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveWording() => _work(
    () => circularAction(
      context,
      () => _repository.saveDraft(_form.build(widget.semester)),
    ),
  );

  void _openClass(
    CircularClass? block,
    List<CircularClass> all,
    bool editable,
  ) => context.push(
    AppRoutes.bursarCircularClass,
    extra: CircularClassArgs(
      semester: widget.semester,
      block: block,
      all: all,
      editable: editable,
    ),
  );

  Future<void> _publish(List<CircularClass> blocks) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publish this circular?'),
        content: const Text(
          'Each student\u2019s tuition for the semester becomes the total of '
          'their class, and payments already made stay as they are. Once '
          'published, the circular cannot be changed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Publish'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    await _work(
      () => circularAction(
        context,
        () => _repository.publish(widget.semester),
        done: 'Published.',
      ),
    );
  }
}
