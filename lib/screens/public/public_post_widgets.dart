import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/public_post.dart';
import '../../data/services/storage_service.dart';

part 'public_post_widgets_post_picture_state.dart';

/// "5 Mar 2027". Shared by the public screens.
String formatPostDate(DateTime? date) =>
    date == null ? '' : DateFormat('d MMM y').format(date);

/// An uploaded picture. Unpublished ones need the viewer's sign-in.
class PostPicture extends StatefulWidget {
  final PublicPost post;
  final String name;
  final BoxFit fit;
  final double? height;

  const PostPicture({
    super.key,
    required this.post,
    required this.name,
    this.fit = BoxFit.cover,
    this.height,
  });

  @override
  State<PostPicture> createState() => _PostPictureState();
}

/// The picture that stands for a post in lists, or null if it has none.
Widget? postCover(PublicPost post, {double? height}) {
  final pictures = post.pictures;
  if (pictures.isNotEmpty) {
    return PostPicture(
      key: ValueKey(post.pathOf(pictures.first)),
      post: post,
      name: pictures.first,
      height: height,
    );
  }
  final link = post.imageUrl;
  return link == null ? null : PostImage(url: link, height: height);
}

/// One post in a list: category icon, title, a short preview, author, date.
class PostCard extends StatelessWidget {
  final PublicPost post;
  final VoidCallback onTap;

  const PostCard({super.key, required this.post, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isEvent =
        post.category == PublicCategory.event && post.eventDate != null;
    final whenText = isEvent
        ? formatPostDate(post.eventDate)
        : formatPostDate(post.createdAt);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (postCover(post, height: 150) case final cover?) cover,
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(post.category.icon,
                          size: 16, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(
                        post.category.label.toUpperCase(),
                        style: AppTypography.overline(context),
                      ),
                      const Spacer(),
                      if (whenText.isNotEmpty)
                        Text(
                          isEvent ? 'On $whenText' : whenText,
                          style: AppTypography.caption(context),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(post.title, style: AppTypography.heading3(context)),
                  const SizedBox(height: 6),
                  Text(
                    post.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMuted(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${post.authorName} · ${post.authorRoleLabel}',
                    style: AppTypography.caption(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
