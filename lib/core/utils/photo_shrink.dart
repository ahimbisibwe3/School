import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Crops a picture to a centred square of [side] pixels, as a JPEG. Null when
/// the bytes are not a picture.
Uint8List? shrinkPhoto(Uint8List bytes, {int side = 256}) {
  try {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final square =
        img.copyResizeCropSquare(img.bakeOrientation(decoded), side);
    return Uint8List.fromList(img.encodeJpg(square, quality: 80));
  } catch (_) {
    return null;
  }
}
