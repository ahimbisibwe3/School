import 'package:material_ui/material_ui.dart';

/// Centers a readable-width page while keeping short windows scrollable.
class CenteredPageContent extends StatelessWidget {
  final double maxWidth;
  final EdgeInsets padding;
  final Widget child;

  const CenteredPageContent({
    super.key,
    required this.maxWidth,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - padding.vertical)
                .clamp(0.0, double.infinity)
                .toDouble(),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}