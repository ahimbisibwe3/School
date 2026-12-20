// ignore_for_file: invalid_use_of_protected_member
part of 'public_review_screen.dart';

extension _PublicReviewScreenStateLoad on _PublicReviewScreenState {
  Future<void> _load() async {
    setState(() {
      _loadError = null;
      _posts = null;
    });
    try {
      final posts = await _repository.fetchPending();
      if (mounted) setState(() => _posts = posts);
    } catch (e) {
      if (mounted) setState(() => _loadError = UnknownFailure(e.toString()));
    }
  }

  Future<void> _decide(PublicPost post, PostStatus status) async {
    setState(() => _busyId = post.id);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repository.moderate(post.id, status);
      if (!mounted) return;
      setState(() => _posts = _posts?.where((p) => p.id != post.id).toList());
      messenger.showSnackBar(SnackBar(
        content: Text(status == PostStatus.published
            ? 'Published.'
            : 'Rejected.'),
      ));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }
}
