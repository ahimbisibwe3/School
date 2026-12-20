part of 'pick_photo.dart';

Future<Uint8List?> _read(_Source source) async {
  switch (source) {
    case _Source.gallery:
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png'],
        withData: true,
      );
      return result?.files.single.bytes;
    case _Source.camera:
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      return file?.readAsBytes();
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
        return images.isEmpty ? null : await XFile(images.first).readAsBytes();
      } finally {
        await scanner.close();
      }
  }
}
