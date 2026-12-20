import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/theme/app_theme.dart';
import 'package:configsch_mobile_app/widgets/common/auth_scaffold.dart';

/// WCAG contrast ratio between two colours (1 to 21).
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  // The sign-in screens use white text on the brand colour. A card inside
  // them must stay readable whichever theme the phone is in: with the app's
  // light card colour the text was white on white.
  for (final entry in {
    'light': AppTheme.lightTheme,
    'dark': AppTheme.darkTheme,
  }.entries) {
    group('welcome look on the ${entry.key} theme', () {
      final theme = AuthScaffold.theme(entry.value);
      final card = theme.cardTheme.color!;

      test('card text and icons are readable', () {
        expect(_contrast(card, theme.colorScheme.onSurface), greaterThan(4.5));
        expect(_contrast(card, Colors.white), greaterThan(4.5));
      });

      test('a card subtitle is readable', () {
        expect(_contrast(card, AuthScaffold.cardSubtitle), greaterThan(4.5));
      });

      test('an open dropdown list is readable', () {
        expect(_contrast(theme.canvasColor, Colors.white), greaterThan(4.5));
      });

      test('a card stands out from the background', () {
        expect(_contrast(card, theme.scaffoldBackgroundColor), greaterThan(1.2));
      });
    });
  }
}
