// ignore_for_file: invalid_use_of_protected_member
part of 'public_feed.dart';

extension _FeedStateLoad on _FeedState {
  Future<List<PublicPost>> _load() {
    if (widget.category == PublicCategory.event) {
      return _repository.fetchUpcomingEvents();
    }
    return _repository.fetchPublished(
      category: widget.category,
      limit: widget.category == PublicCategory.gallery ? 40 : 20,
    );
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    try {
      await next;
    } catch (_) {
      // The FutureBuilder shows the error; do not throw into the indicator.
    }
  }

  Future<void> _open(PublicPost post) async {
    final changed =
        await context.push<bool>(AppRoutes.publicPost, extra: post);
    // Edited, deleted or removed: show the feed as it is now.
    if (changed == true && mounted) await _refresh();
  }

  String get _emptyMessage {
    switch (widget.category) {
      case PublicCategory.event:
        return 'No upcoming events have been added yet.';
      case PublicCategory.gallery:
        return 'No gallery photos yet.';
      default:
        return 'Nothing has been posted here yet. Check back soon.';
    }
  }
}
