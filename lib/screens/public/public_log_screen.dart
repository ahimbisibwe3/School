import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/errors/app_failure.dart';
import '../../core/router/app_routes.dart';
import '../../data/models/public_post.dart';
import '../../data/repositories/public_post_history.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import 'post_status_note.dart';
import 'public_post_widgets.dart';

/// All posts, newest first.
class PublicLogScreen extends StatefulWidget {
  const PublicLogScreen({super.key});

  @override
  State<PublicLogScreen> createState() => _PublicLogScreenState();
}

class _PublicLogScreenState extends State<PublicLogScreen> {
  static const _page = 50;

  final _repository = PublicPostHistoryRepository();
  int _limit = _page;
  late Future<List<PublicPost>> _posts = _repository.fetchLog(limit: _limit);

  void _load() => setState(() {
        _posts = _repository.fetchLog(limit: _limit);
      });

  Future<void> _open(PublicPost post) async {
    final changed =
        await context.push<bool>(AppRoutes.publicPost, extra: post);
    if (changed == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post log')),
      body: FutureBuilder<List<PublicPost>>(
        future: _posts,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const AppLoadingIndicator();
          }
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: const UnknownFailure('Could not load the log.'),
              onRetry: _load,
            );
          }
          final posts = snapshot.data!;
          if (posts.isEmpty) {
            return const AppEmptyState(
              icon: Icons.history,
              title: 'No posts yet',
              message: 'Every post will be listed here.',
            );
          }
          return ListView(
            children: [
              for (final post in posts)
                ListTile(
                  leading: Icon(post.category.icon),
                  title: Text(post.title),
                  subtitle: Text(
                    '${post.authorName} · ${post.authorRoleLabel}'
                    ' · ${formatPostDate(post.createdAt)}\n'
                    '${PostStatusNote.textFor(post)}'
                    '${post.wasEdited ? ' · edited' : ''}',
                  ),
                  isThreeLine: true,
                  onTap: () => _open(post),
                ),
              if (posts.length == _limit)
                TextButton(
                  onPressed: () {
                    _limit += _page;
                    _load();
                  },
                  child: const Text('Show older posts'),
                ),
            ],
          );
        },
      ),
    );
  }
}
