import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

part 'photo_crop_screen_measure.dart';

/// Move and zoom a picture inside a square. Returns the square as a PNG.
class PhotoCropScreen extends StatefulWidget {
  final Uint8List bytes;
  const PhotoCropScreen({super.key, required this.bytes});

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  final _boundary = GlobalKey();
  TransformationController? _controller;
  Size? _picture;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picture = _picture;
    return Scaffold(
      appBar: AppBar(title: const Text('Crop photo')),
      body: Center(
        child: _failed
            ? const Text('That picture could not be opened.')
            : picture == null
                ? const CircularProgressIndicator()
                : LayoutBuilder(
                    builder: (_, box) => _crop(
                      picture,
                      math.max(
                        120,
                        math.min(box.maxWidth - 32, box.maxHeight - 140),
                      ),
                    ),
                  ),
      ),
    );
  }
}
