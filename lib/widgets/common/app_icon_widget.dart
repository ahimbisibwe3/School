part of 'app_icon.dart';

/// Draws either a coloured [AppIconData] or a plain Material [IconData], so
/// screens can move over one icon at a time. Colour icons keep their own
/// colours; [color] only applies to Material icons.
class AppIcon extends StatelessWidget {
  final Object icon;
  final double size;
  final Color? color;

  const AppIcon(this.icon, {super.key, this.size = 24, this.color});

  @override
  Widget build(BuildContext context) {
    final i = icon;
    if (i is AppIconData) {
      // Align loosens the parent's minimum size (a TextField prefix, an
      // IconButton) so the picture stays [size] and is centred, as a Material
      // Icon is, instead of being stretched to fill the slot.
      return Align(
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox.square(
          dimension: size,
          child: Image.asset(
            i.asset,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      );
    }
    return Icon(i as IconData, size: size, color: color);
  }
}
