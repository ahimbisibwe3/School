import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/user_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/public_post.dart';
import '../../data/repositories/public_post_history.dart';
import '../../data/repositories/public_post_repository.dart';
import '../../providers/auth_provider.dart';
import 'post_attachments.dart';
import 'post_status_note.dart';
import 'public_post_widgets.dart';
import 'remove_post_dialog.dart';

part 'public_post_detail_screen_edit.dart';
part 'public_post_detail_screen_content.dart';

/// One post; owner edits or deletes, Principal level removes. Pops true on
/// change.
class PublicPostDetailScreen extends StatefulWidget {
  final PublicPost post;

  const PublicPostDetailScreen({super.key, required this.post});

  @override
  State<PublicPostDetailScreen> createState() => _PublicPostDetailScreenState();
}

class _PublicPostDetailScreenState extends State<PublicPostDetailScreen> {
  final _repository = PublicPostHistoryRepository();
  final _posts = PublicPostRepository();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final auth = context.watch<AuthProvider>();

    final isModerator =
        auth.isUsableStaffSession && auth.resolvedRole!.canModeratePublic;
    final isLogReader =
        auth.isUsableStaffSession && auth.resolvedRole!.canReadPublicLog;
    final isOwner = auth.canPostPublicly &&
        auth.firebaseUser?.uid == post.authorId;
    final live = post.status == PostStatus.published ||
        post.status == PostStatus.pending;
    final canDelete = isOwner &&
        (live || post.status == PostStatus.archived);
    final canRemove = isModerator && post.status != PostStatus.removed;

    return Scaffold(
      appBar: AppBar(
        title: Text(post.category.label),
        actions: [
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else ...[
            if (post.wasEdited && (isOwner || isLogReader))
              IconButton(
                icon: const AppIcon(AppIcons.overtime),
                tooltip: 'Earlier versions',
                onPressed: () => context.push(
                  AppRoutes.publicHistory,
                  extra: post,
                ),
              ),
            if (isOwner && live)
              IconButton(
                icon: const AppIcon(AppIcons.pencil),
                tooltip: 'Edit post',
                onPressed: _edit,
              ),
            if (isOwner && live)
              IconButton(
                icon: const Icon(Icons.archive_outlined),
                tooltip: 'Withdraw post',
                onPressed: _withdraw,
              ),
            if (canDelete)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Delete post',
                onPressed: _delete,
              ),
            if (canRemove)
              IconButton(
                icon: const AppIcon(AppIcons.prohibited),
                tooltip: 'Remove post',
                onPressed: () => _remove(auth.staffAccount!.name),
              ),
          ],
        ],
      ),
      body: ListView(
        children: [
          if (postCover(post, height: 240) case final cover?) cover,
          _postContent(context, post),
        ],
      ),
    );
  }
}
