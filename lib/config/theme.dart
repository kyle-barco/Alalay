import 'package:flutter/material.dart';

/// Large-text, high-contrast theme for older eyes.
///
/// * Body text starts at 20 sp; the Setup reading check scales it further
///   through the app-wide `textScaler`.
/// * Every button is at least 64 dp tall (Material's minimum is 48 dp).
/// * Colours always come with text or icons; colour alone never carries
///   meaning.
abstract final class AlalayTheme {
  static const double minButtonHeight = 64;
  static const double gutter = 20;

  // Contrast ratios against the background are above 7:1 (WCAG AAA) for
  // text colours.
  static const Color ink = Color(0xFF111111);
  static const Color background = Color(0xFFFFFDF7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFF0B3D91);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color confirm = Color(0xFF145A1F);
  static const Color danger = Color(0xFFA30000);
  static const Color highlight = Color(0xFFFFE066);

  /// Behind the line being read; ink on it stays above 7:1.
  static const Color highlightPale = Color(0xFFFFF6CC);

  /// Height of the five-tab bar.
  static const double tabBarHeight = 84;
  static const Color outline = Color(0xFF3A3A3A);

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: onPrimary,
      secondary: confirm,
      onSecondary: onPrimary,
      error: danger,
      onError: onPrimary,
      surface: surface,
      onSurface: ink,
      outline: outline,
    );

    const textTheme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      headlineSmall: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      titleLarge: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      titleMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      bodyLarge: TextStyle(fontSize: 22, height: 1.4, color: ink),
      bodyMedium: TextStyle(fontSize: 20, height: 1.4, color: ink),
      bodySmall: TextStyle(fontSize: 18, height: 1.4, color: ink),
      labelLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    const buttonSize = Size(double.infinity, minButtonHeight);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 16);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        centerTitle: true,
        toolbarHeight: 72,
        titleTextStyle: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: onPrimary,
        ),
        iconTheme: IconThemeData(size: 32, color: onPrimary),
      ),
      iconTheme: const IconThemeData(size: 32, color: ink),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          side: const BorderSide(color: primary, width: 3),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(minButtonHeight, minButtonHeight),
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(minButtonHeight, minButtonHeight),
          iconSize: 32,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: outline, width: 2),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(borderSide: BorderSide(width: 2)),
        contentPadding: EdgeInsets.all(20),
        labelStyle: TextStyle(fontSize: 22),
      ),
      sliderTheme: const SliderThemeData(trackHeight: 8),
      snackBarTheme: const SnackBarThemeData(
        contentTextStyle: TextStyle(fontSize: 22),
      ),
    );
  }
}
