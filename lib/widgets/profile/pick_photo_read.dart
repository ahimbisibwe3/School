part of 'pick_photo.dart';

/// Largest picture accepted before it is cropped and shrunk.
const maxPickedPhotoBytes = 5 * 1024 * 1024;

class _TooBig implements Exception {}

/// A camera photo Android finished after it had closed the app to free memory.
/// The next photo choice offers it, so the picture is not lost.
Uint8List? recoveredPhoto;

/// Call once at start-up (Android only has anything to recover).
Future<void> recoverLostPhoto() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    final lost = await ImagePicker().retrieveLostData();
    final file = lost.isEmpty ? null : lost.file;
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length <= maxPickedPhotoBytes) recoveredPhoto = bytes;
  } catch (_) {
    // Nothing to recover.
  }
}

Uint8List? _capped(Uint8List? bytes) {
  if (bytes != null && bytes.length > maxPickedPhotoBytes) throw _TooBig();
  return bytes;
}

Future<Uint8List?> _read(_Source source) async {
  switch (source) {
    case _Source.recovered:
      final bytes = recoveredPhoto;
      recoveredPhoto = null;
      return bytes;
    case _Source.gallery:
      // Any picture type the phone can show (jpg, png, webp, heic, gif, bmp).
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: kIsWeb,
      );
      final file = result?.files.single;
      if (file == null) return null;
      if (file.size > maxPickedPhotoBytes) throw _TooBig();
      if (file.bytes != null) return _capped(file.bytes);
      final path = file.path;
      return path == null ? null : _capped(await XFile(path).readAsBytes());
    case _Source.camera:
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      return file == null ? null : _capped(await file.readAsBytes());
    case _Source.scan:
      // Finds the edges of the printed photo and crops to them.
      final scanner = DocumentScanner(
        options: DocumentScannerOptions(
          documentFormat: DocumentFormat.jpeg,
          mode: ScannerMode.full,
          pageLimit: 1,
          isGalleryImport: true,
        ),
      );
      try {
        final images = (await scanner.scanDocument()).images;
        return images.isEmpty
            ? null
            : _capped(await XFile(images.first).readAsBytes());
      } finally {
        await scanner.close();
      }
  }
}
