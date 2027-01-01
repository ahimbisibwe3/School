part of 'auth_scaffold.dart';

ThemeData _authTheme(ThemeData base) {
  const white = Colors.white;
  const outline = Colors.white70;
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: color, width: width),
      );
  final whiteButton = ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.disabled) ? Colors.white38 : white,
    ),
    foregroundColor: const WidgetStatePropertyAll(AppColors.primary),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(vertical: 16, horizontal: 20),
    ),
  );
  return base.copyWith(
    brightness: Brightness.dark,
    // Plain Text widgets default to dark text, which vanishes here.
    textTheme: base.textTheme.apply(bodyColor: white, displayColor: white),
    scaffoldBackgroundColor: AppColors.primary,
    // A dropdown's open list is drawn in the canvas colour, which stays
    // white on the phone's light theme: white text on white.
    canvasColor: AppColors.primaryLight,
    colorScheme: const ColorScheme.dark(
      primary: white,
      onPrimary: AppColors.primary,
      surface: AppColors.primary,
      // Cards (such as fee records) stand out from the background.
      surfaceContainerLow: AppColors.primaryLight,
      onSurface: white,
      onSurfaceVariant: outline,
      outline: outline,
      error: Color(0xFFFFB4AB),
    ),
    // The app's own card theme is the light surface colour, which makes
    // this look's white text and icons vanish. Cards here are a lighter
    // shade of the brand colour, in light and dark mode alike.
    cardTheme: CardThemeData(
      color: AppColors.primaryLight,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: white,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: border(outline),
      enabledBorder: border(outline),
      focusedBorder: border(white, 2),
      errorBorder: border(const Color(0xFFFFB4AB)),
      focusedErrorBorder: border(const Color(0xFFFFB4AB), 2),
      labelStyle: const TextStyle(color: outline),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(style: whiteButton),
    filledButtonTheme: FilledButtonThemeData(style: whiteButton),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: white,
        side: const BorderSide(color: white, width: 1.5),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: white),
    ),
  );
}
