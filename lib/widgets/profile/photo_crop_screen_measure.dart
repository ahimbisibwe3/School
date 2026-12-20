// ignore_for_file: invalid_use_of_protected_member
part of 'photo_crop_screen.dart';

extension _PhotoCropScreenStateMeasure on _PhotoCropScreenState {
  Future<void> _measure() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.bytes);
      final image = (await codec.getNextFrame()).image;
      final size = Size(image.width.toDouble(), image.height.toDouble());
      image.dispose();
      codec.dispose();
      if (mounted) setState(() => _picture = size);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _use(double side) async {
    setState(() => _busy = true);
    final render =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 512 / side);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (mounted) Navigator.of(context).pop(data?.buffer.asUint8List());
  }

  Widget _crop(Size picture, double side) {
    // The shorter side fills the square; the picture starts centred.
    final scale = side / math.min(picture.width, picture.height);
    final width = picture.width * scale;
    final height = picture.height * scale;
    _controller ??= TransformationController(
      Matrix4.translationValues((side - width) / 2, (side - height) / 2, 0),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
          child: RepaintBoundary(
            key: _boundary,
            child: SizedBox.square(
              dimension: side,
              child: ClipRect(
                child: InteractiveViewer(
                  transformationController: _controller,
                  constrained: false,
                  minScale: 1,
                  maxScale: 5,
                  child: Image.memory(
                    widget.bytes,
                    width: width,
                    height: height,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Drag and zoom until the face is in the square.'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy ? null : () => _use(side),
          child: const Text('Use photo'),
        ),
      ],
    );
  }
}
