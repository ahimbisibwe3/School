import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/theme/app_theme.dart';

/// WCAG contrast ratio between two opaque colours.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  // Tabs are drawn on the app bar, so their labels and the active-tab
  // indicator must stand out from the app bar's own background in BOTH
  // themes. In light mode they once did not (dark labels and a teal
  // indicator on a teal bar), which made the tabs unreadable.
  for (final entry in {
    'light': AppTheme.lightTheme,
    'dark': AppTheme.darkTheme,
  }.entries) {
    group('${entry.key} theme tab bar', () {
      final theme = entry.value;
      final bar = theme.appBarTheme.backgroundColor!;
      final tabs = theme.tabBarTheme;

      test('the active tab label is easy to read on the app bar', () {
        expect(_contrast(tabs.labelColor!, bar), greaterThanOrEqualTo(4.5));
      });

      test('the other tab labels are still readable on the app bar', () {
        final shown = Color.alphaBlend(tabs.unselectedLabelColor!, bar);
        expect(_contrast(shown, bar), greaterThanOrEqualTo(3.0));
      });

      test('the active tab is marked by an indicator that shows', () {
        expect(_contrast(tabs.indicatorColor!, bar), greaterThanOrEqualTo(3.0));
      });

      test('the active tab is told apart from the others', () {
        expect(tabs.labelColor, isNot(tabs.unselectedLabelColor));
        expect(tabs.labelStyle!.fontWeight!.value,
            greaterThan(tabs.unselectedLabelStyle!.fontWeight!.value));
      });

      test('tabs use the same colour as the rest of the app bar', () {
        expect(tabs.labelColor, theme.appBarTheme.foregroundColor);
      });
    });
  }
}
