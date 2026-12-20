import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:configsch_mobile_app/core/utils/photo_shrink.dart';
import 'package:configsch_mobile_app/widgets/profile/profile_avatar.dart';

void main() {
  test('a large picture becomes a small square', () {
    final big = Uint8List.fromList(img.encodePng(img.Image(1200, 800)));
    final small = shrinkPhoto(big)!;
    final decoded = img.decodeImage(small)!;
    expect(decoded.width, 256);
    expect(decoded.height, 256);
    expect(small.length, lessThan(200 * 1024));
  });

  test('what is not a picture is refused', () {
    expect(shrinkPhoto(Uint8List.fromList([1, 2, 3])), isNull);
  });

  test('initials', () {
    expect(initialsOf('  mary anne banda '), 'MA');
    expect(initialsOf(''), '');
  });
}
