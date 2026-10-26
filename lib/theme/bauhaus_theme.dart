import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Färger från bauhaus.se (gult varumärke, röd logotyp/CTA, ljusgrå yta).
abstract final class BauhausColors {
  static const yellow = Color(0xFFFFD300);
  static const red = Color(0xFFCC0000);
  static const redDark = Color(0xFF8C0000);
  static const ink = Color(0xFF111111);
  static const canvas = Color(0xFFF4F4F4);
}

ThemeData bauhausTheme() {
  final base = ColorScheme.fromSeed(
    seedColor: BauhausColors.red,
    brightness: Brightness.light,
    primary: BauhausColors.red,
    onPrimary: Colors.white,
    secondary: BauhausColors.yellow,
    onSecondary: BauhausColors.ink,
    surface: Colors.white,
    error: BauhausColors.redDark,
  );

  final textTheme = GoogleFonts.sourceSans3TextTheme().apply(
    bodyColor: BauhausColors.ink,
    displayColor: BauhausColors.ink,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: base,
    scaffoldBackgroundColor: BauhausColors.canvas,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: BauhausColors.yellow,
      foregroundColor: BauhausColors.ink,
      elevation: 0,
      titleTextStyle: GoogleFonts.sourceSans3(
        color: BauhausColors.ink,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
      iconTheme: const IconThemeData(color: BauhausColors.ink),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: BauhausColors.red,
      foregroundColor: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BauhausColors.red,
        foregroundColor: Colors.white,
      ),
    ),
    chipTheme: ChipThemeData(
      selectedColor: BauhausColors.yellow,
      checkmarkColor: BauhausColors.ink,
      side: const BorderSide(color: Color(0xFFD9D9D9)),
      labelStyle: GoogleFonts.sourceSans3(color: BauhausColors.ink),
    ),
    dividerColor: const Color(0xFFD9D9D9),
  );
}
