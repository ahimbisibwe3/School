import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/public_post.dart';
import 'public_post_widgets.dart';

class GalleryTile extends StatelessWidget {
  final PublicPost post;
  final VoidCallback onTap;

  const GalleryTile({super.key, required this.post, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            postCover(post) ?? Container(color: Colors.black12),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: AppColors.primaryDark.withAlpha(200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(
                  post.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
