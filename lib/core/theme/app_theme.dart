import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';
import 'app_typography.dart';

part 'app_theme_components.dart';

/// Light and dark themes, both seeded from AppColors.primary so dark mode stays
/// legible.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _buildTheme(Brightness.light);

  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    ).copyWith(
      // Light pins exact brand colours; dark keeps seeded tones (except error).
      primary: isDark ? null : AppColors.primary,
      secondary: isDark ? null : AppColors.secondary,
      error: AppColors.error,
      surface: isDark ? null : AppColors.surface,
    );

    // App bar foreground: white in light, normal text in dark.
    final barForeground = isDark ? colorScheme.onSurface : AppColors.surface;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor:
          isDark ? colorScheme.surface : AppColors.background,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: isDark ? colorScheme.surface : AppColors.primary,
        foregroundColor: barForeground,
      ),
      // Tabs use app bar colours, or they vanish in light mode.
      tabBarTheme: _tabBarTheme(colorScheme, barForeground, isDark),
      elevatedButtonTheme: _elevatedButtonTheme(colorScheme),
      outlinedButtonTheme: _outlinedButtonTheme(colorScheme),
      inputDecorationTheme: _inputTheme(colorScheme),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      // No textTheme: screens call AppTypography directly.
    );
  }
}
