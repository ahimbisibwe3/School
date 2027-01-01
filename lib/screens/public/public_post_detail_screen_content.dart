part of 'public_post_detail_screen.dart';

extension _PostDetailContent on _PublicPostDetailScreenState {
  Widget _postContent(BuildContext context, PublicPost post) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(post.title, style: AppTypography.heading2(context)),
          const SizedBox(height: 8),
          Text(
            '${post.authorName} · ${post.authorRoleLabel}'
            '${post.createdAt == null ? '' : ' · ${formatPostDate(post.createdAt)}'}',
            style: AppTypography.caption(context),
          ),
          if (post.wasEdited)
            Text(
              'Edited ${formatPostDate(post.editedAt)}',
              style: AppTypography.caption(context),
            ),
          if (!post.isPublished)
            PostStatusNote(post: post),
          if (post.category == PublicCategory.event &&
              post.eventDate != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const AppIcon(AppIcons.spiralCalendar,
                    size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  formatPostDate(post.eventDate),
                  style: AppTypography.heading3(context),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          SelectableText(post.body, style: AppTypography.body(context)),
          PostAttachments(post: post),
        ],
      ),
    );
  }
}
