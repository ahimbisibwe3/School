part of 'pick_photo.dart';

/// The one way a photo is chosen: storage everywhere, camera and printed
/// passport scanning on Android, then a crop and shrink. Null when cancelled
/// or unusable.
Future<Uint8List?> pickPhoto(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  void failed() => messenger.showSnackBar(const SnackBar(
        content: Text('That picture could not be used. Choose another.'),
      ));

  var source = _Source.gallery;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    final chosen = await showModalBottomSheet<_Source>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, icon, label) in const [
              (_Source.gallery, Icons.photo_library, 'Choose from device'),
              (_Source.camera, Icons.photo_camera, 'Take a photo'),
              (_Source.scan, Icons.document_scanner, 'Scan a passport photo'),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                onTap: () => Navigator.of(ctx).pop(value),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return null;
    source = chosen;
  }

  Uint8List? data;
  try {
    data = await _read(source);
  } catch (_) {
    failed();
    return null;
  }
  if (data == null) return null;

  final cropped = await navigator.push<Uint8List>(
    MaterialPageRoute(builder: (_) => PhotoCropScreen(bytes: data!)),
  );
  if (cropped == null) return null;
  final small = await compute(shrinkPhoto, cropped);
  if (small == null || small.length > maxImageBytes) {
    failed();
    return null;
  }
  return small;
}
