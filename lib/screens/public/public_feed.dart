import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/errors/app_failure.dart';
import '../../core/router/app_routes.dart';
import '../../data/models/public_post.dart';
import '../../data/repositories/public_post_repository.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import 'public_post_widgets.dart';
import 'public_gallery_tile.dart';

part 'public_feed_load.dart';

class Feed extends StatefulWidget {
  final PublicCategory? category;
  final int refreshToken;

  const Feed({super.key, required this.category, required this.refreshToken});

  @override
  State<Feed> createState() => _FeedState();
}

class _FeedState extends State<Feed> with AutomaticKeepAliveClientMixin {
  final _repository = PublicPostRepository();
  late Future<List<PublicPost>> _future;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant Feed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      setState(() => _future = _load());
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<PublicPost>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const AppLoadingIndicator();
          }
          if (snapshot.hasError) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                const SizedBox(height: 60),
                AppErrorDisplay(
                  failure: UnknownFailure(snapshot.error.toString()),
                  onRetry: _refresh,
                ),
              ],
            );
          }

          final posts = snapshot.data ?? const <PublicPost>[];
          if (posts.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                const SizedBox(height: 60),
                AppEmptyState(
                  icon: widget.category?.icon ?? Icons.campaign,
                  title: 'Nothing here yet',
                  message: _emptyMessage,
                ),
              ],
            );
          }

          if (widget.category == PublicCategory.gallery) {
            return GridView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: posts.length,
              itemBuilder: (context, i) => GalleryTile(
                post: posts[i],
                onTap: () => _open(posts[i]),
              ),
            );
          }

          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 8, bottom: 96),
            itemCount: posts.length,
            itemBuilder: (context, i) =>
                PostCard(post: posts[i], onTap: () => _open(posts[i])),
          );
        },
      ),
    );
  }
}
