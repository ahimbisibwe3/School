import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

part 'auth_scaffold_theme.dart';

/// Shared frame for the sign-in screens, in the welcome screen's look (brand
/// background, white text, fields and buttons): the school logo fills the space above
/// [child] and shrinks as the keyboard takes room, so the form stays in view.
/// If even the form does not fit, the page scrolls.
class AuthScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final double maxWidth;

  const AuthScaffold({
    super.key,
    required this.title,
    required this.child,
    this.maxWidth = 480,
  });

  /// The largest the logo gets.
  static const double maxLogo = 240;

  /// Secondary text on a card in this look (a list row's subtitle). Pale
  /// enough to read on [AppColors.primaryLight] (contrast above 4.5).
  static const Color cardSubtitle = Color(0xFFF2F7F9);

  /// The welcome look for everything inside: white on the brand colour. Also used
  /// by screens that are not built on [AuthScaffold].
  static ThemeData theme(ThemeData base) => _authTheme(base);

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: theme(Theme.of(context)),
      child: Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Column(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: maxLogo,
                                  maxHeight: maxLogo,
                                ),
                                child: Image.asset(
                                  'assets/icons/app_icon.png',
                                  fit: BoxFit.contain,
                                  semanticLabel:
                                      'configsch logo',
                                ),
                              ),
                            ),
                          ),
                        ),
                        child,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
