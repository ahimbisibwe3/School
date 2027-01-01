import 'package:flutter/widgets.dart';

/// A group of action buttons that fits the space it is given.
///
/// Narrow (a phone): the buttons stack one under another, each the full width,
/// with an even gap. Wide (a tablet or desktop): they sit side by side and wrap
/// onto further lines with the same gap in both directions. Nothing here is a
/// fixed height or width: the buttons keep their theme's size, which follows
/// the person's text size, and the gap steps up with the width.
class ActionStack extends StatelessWidget {
  const ActionStack({
    super.key,
    required this.children,
    this.breakpoint = 600,
  });

  final List<Widget> children;

  /// The width, in logical pixels, from which the buttons sit side by side.
  final double breakpoint;

  /// The gap for a given width: tighter on small phones, roomier on wide ones.
  @visibleForTesting
  static double gapFor(double width, double breakpoint) {
    if (width < 360) return 8;
    if (width < breakpoint) return 12;
    return 16;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // An unbounded width (inside a row, say) is treated as wide.
        final width = constraints.maxWidth;
        final gap = gapFor(width, breakpoint);
        if (width >= breakpoint) {
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: children,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(height: gap),
              children[i],
            ],
          ],
        );
      },
    );
  }
}
