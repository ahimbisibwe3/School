part of 'public_post_widgets.dart';

class _PostPictureState extends State<PostPicture> {
  late final Future<Map<String, String>> _headers =
      widget.post.status == PostStatus.published
          ? Future.value(<String, String>{})
          : StorageService().optionalHeaders();

  @override
  Widget build(BuildContext context) {
    final String url;
    try {
      url = StorageService()
          .urlFor(widget.post.pathOf(widget.name))
          .toString();
    } on Exception {
      return SizedBox(
        height: widget.height,
        child: const Center(child: Icon(Icons.broken_image)),
      );
    }
    return FutureBuilder<Map<String, String>>(
      future: _headers,
      builder: (context, snapshot) => snapshot.hasData
          ? PostImage(
              url: url,
              headers: snapshot.data,
              fit: widget.fit,
              height: widget.height,
            )
          : SizedBox(height: widget.height),
    );
  }
}

/// Network image with placeholder.
class PostImage extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final double? height;
  final Map<String, String>? headers;

  const PostImage({
    super.key,
    required this.url,
    this.headers,
    this.fit = BoxFit.cover,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: url,
      httpHeaders: headers,
      fit: fit,
      width: double.infinity,
      height: height,
      placeholder: (_, __) => Container(
        height: height,
        color: Colors.black12,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(strokeWidth: 2),
      ),
      errorWidget: (_, __, ___) => Container(
        height: height,
        color: Colors.black12,
        alignment: Alignment.center,
        child: const Icon(Icons.broken_image, color: Colors.black38),
      ),
    );
  }
}
