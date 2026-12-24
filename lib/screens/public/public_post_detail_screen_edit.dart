// ignore_for_file: invalid_use_of_protected_member
part of 'public_post_detail_screen.dart';

extension _PublicPostDetailScreenStateEdit on _PublicPostDetailScreenState {
  Future<void> _edit() async {
    final saved = await context.push<bool>(
      AppRoutes.publicEdit,
      extra: widget.post,
    );
    // The post shown here is the old one, so go back to a fresh list.
    if (saved == true && mounted) context.pop(true);
  }

  Future<void> _withdraw() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Withdraw this post?'),
        content: const Text(
          'It will no longer be shown in the public space, but you can still '
          'see it marked as withdrawn. It cannot be posted again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Withdraw'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _change(
      () => _repository.withdraw(widget.post.id),
      'Post withdrawn.',
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this post?'),
        content: const Text(
          'It will no longer be visible in the public space. The school '
          'keeps a record of it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _change(() => _repository.hide(widget.post.id), 'Post deleted.');
  }

  Future<void> _remove(String adminName) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const RemovePostDialog(),
    );
    if (!mounted || reason == null) return;
    await _change(
      () => _repository.remove(
        widget.post,
        adminName: adminName,
        reason: reason,
      ),
      'Post removed.',
    );
  }

  Future<void> _change(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
      if (mounted) context.pop(true);
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) setState(() => _busy = false);
    }
  }
}
