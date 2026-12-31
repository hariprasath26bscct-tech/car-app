import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const yellow = Color(0xFFFFD229);
  static const black = Color(0xFF171717);

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: yellow,
          brightness: Brightness.light,
        ).copyWith(
          primary: yellow,
          onPrimary: black,
          secondary: black,
          onSecondary: Colors.white,
          surface: const Color(0xFFFFFEF8),
          onSurface: black,
        ),
    scaffoldBackgroundColor: const Color(0xFFFFF9E8),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontSize: 27, color: black),
      headlineMedium: TextStyle(fontSize: 32, color: black),
      titleLarge: TextStyle(fontSize: 23, color: black),
      titleMedium: TextStyle(fontSize: 19, color: black),
      bodyLarge: TextStyle(fontSize: 18, color: black),
      bodyMedium: TextStyle(fontSize: 16, color: black),
      bodySmall: TextStyle(fontSize: 14, color: Color(0xFF49453A)),
      labelLarge: TextStyle(fontSize: 16, color: black),
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      color: Color(0xFFFFFEF8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Color(0xFFFFFEF8),
      indicatorColor: yellow,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: yellow,
        foregroundColor: black,
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
    ),
  );

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: yellow,
          brightness: Brightness.dark,
        ).copyWith(
          primary: yellow,
          onPrimary: black,
          secondary: yellow,
          onSecondary: black,
          surface: const Color(0xFF202020),
          onSurface: Colors.white,
        ),
    scaffoldBackgroundColor: black,
    cardTheme: const CardThemeData(
      elevation: 0,
      color: Color(0xFF202020),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
    ),
  );
}
