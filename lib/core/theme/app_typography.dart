import 'package:material_ui/material_ui.dart';

/// Roboto (assets/fonts); Medium is needed for w600.
const String kAppFontFamily = 'Roboto';

/// Text styles are methods taking context, so colours follow light/dark.
class AppTypography {
  AppTypography._();

  static TextStyle heading1(BuildContext context) => TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
      );

  static TextStyle heading2(BuildContext context) => TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.secondary,
      );

  static TextStyle heading3(BuildContext context) => TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      );

  static TextStyle body(BuildContext context) => TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.normal,
        color: Theme.of(context).colorScheme.onSurface,
        height: 1.4,
      );

  static TextStyle bodyMuted(BuildContext context) => TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  static TextStyle caption(BuildContext context) => TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  static TextStyle button(BuildContext context) => TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onPrimary,
      );

  /// Small uppercase section label.
  static TextStyle overline(BuildContext context) => TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        letterSpacing: 0.8,
      );

  /// Heading for a form in a card.
  static TextStyle cardTitle(BuildContext context) => TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface,
      );

  /// Full-screen intro heading (e.g. "Create your tutor account").
  static TextStyle screenTitle(BuildContext context) => TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface,
      );

  /// Welcome screen tagline. No context: its background is always dark.
  static const TextStyle tagline = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 13,
    fontStyle: FontStyle.italic,
    letterSpacing: 1,
  );
}
