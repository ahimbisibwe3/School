import 'package:material_ui/material_ui.dart';
import '../../data/models/public_post.dart';
import 'public_post_widgets.dart';

/// Why a post is hidden (owner and log readers).
class PostStatusNote extends StatelessWidget {
  final PublicPost post;

  const PostStatusNote({super.key, required this.post});

  static String textFor(PublicPost post) => switch (post.status) {
        PostStatus.published => 'Published',
        PostStatus.pending => 'Waiting for review',
        PostStatus.archived => 'Withdrawn',
        PostStatus.deleted => 'Deleted by its owner',
        PostStatus.removed => [
            'Removed',
            if (post.removedByName != null) ' by ${post.removedByName}',
            if (post.removedAt != null)
              ' on ${formatPostDate(post.removedAt)}',
            if (post.removedReason != null) ': ${post.removedReason}',
          ].join(),
      };

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          textFor(post),
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      );
}
