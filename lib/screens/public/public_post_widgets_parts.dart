part of 'public_post_widgets.dart';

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
