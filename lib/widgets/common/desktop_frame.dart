import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps signed-in screens in a centred column on a PC, like the login form.
class DesktopFrame extends StatelessWidget {
  final bool enabled;
  final Widget child;

  const DesktopFrame({super.key, required this.enabled, required this.child});

  /// The widest the column gets.
  static const double maxWidth = 720;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final framed = enabled &&
        defaultTargetPlatform == TargetPlatform.windows &&
        media.size.width > maxWidth;
    final width = framed ? maxWidth : media.size.width;
    // The same tree either way, so the router keeps its place.
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: SizedBox(
          width: width,
          height: media.size.height,
          child: MediaQuery(
            data: media.copyWith(size: Size(width, media.size.height)),
            child: child,
          ),
        ),
      ),
    );
  }
}
