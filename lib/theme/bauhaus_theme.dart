import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Färger från bauhaus.se (gult accent, röd CTA, vit navigation).
abstract final class BauhausColors {
  static const yellow = Color(0xFFFFD300);
  static const red = Color(0xFFCC0000);
  static const redDark = Color(0xFF8C0000);
  static const redBorder = Color(0xFFB50808);
  static const ink = Color(0xFF111111);
  static const canvas = Color(0xFFF4F4F4);
  static const divider = Color(0xFFD9D9D9);
  static const muted = Color(0xFF595959);
  static const borderSubtle = Color(0xFFB8B8B8);
}

const _buttonRadius = BorderRadius.all(Radius.circular(4));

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

  final label600 = GoogleFonts.sourceSans3(fontWeight: FontWeight.w600);

  final inputBorder = OutlineInputBorder(
    borderRadius: _buttonRadius,
    borderSide: const BorderSide(color: BauhausColors.divider),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: base,
    scaffoldBackgroundColor: Colors.white,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: BauhausColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: GoogleFonts.sourceSans3(
        color: BauhausColors.ink,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
      iconTheme: const IconThemeData(color: BauhausColors.ink),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: BauhausColors.red,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: _buttonRadius),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BauhausColors.red,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 46),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: const RoundedRectangleBorder(borderRadius: _buttonRadius),
        textStyle: label600.copyWith(fontSize: 16, color: Colors.white),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BauhausColors.ink,
        backgroundColor: Colors.white,
        minimumSize: const Size(64, 32),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        side: const BorderSide(color: BauhausColors.borderSubtle),
        shape: const RoundedRectangleBorder(borderRadius: _buttonRadius),
        textStyle: label600.copyWith(fontSize: 14, color: BauhausColors.ink),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: BauhausColors.red,
        shape: const RoundedRectangleBorder(borderRadius: _buttonRadius),
        textStyle: label600.copyWith(fontSize: 14, color: BauhausColors.red),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      hintStyle: GoogleFonts.sourceSans3(color: BauhausColors.muted),
      labelStyle: GoogleFonts.sourceSans3(
        color: BauhausColors.muted,
        fontWeight: FontWeight.w600,
      ),
      floatingLabelStyle: GoogleFonts.sourceSans3(
        color: BauhausColors.ink,
        fontWeight: FontWeight.w600,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: BauhausColors.divider),
      ),
      border: inputBorder,
      fillColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.focused)) {
          return Colors.white;
        }
        return BauhausColors.canvas;
      }),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: BauhausColors.yellow,
      checkmarkColor: BauhausColors.ink,
      side: const BorderSide(color: BauhausColors.divider),
      shape: RoundedRectangleBorder(borderRadius: _buttonRadius),
      labelStyle: GoogleFonts.sourceSans3(
        color: BauhausColors.ink,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      showCheckmark: false,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: BauhausColors.red,
    ),
    badgeTheme: const BadgeThemeData(
      backgroundColor: BauhausColors.red,
      textColor: Colors.white,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: BauhausColors.ink,
      contentTextStyle: GoogleFonts.sourceSans3(color: Colors.white),
      actionTextColor: BauhausColors.yellow,
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(borderRadius: _buttonRadius),
    ),
    bannerTheme: const MaterialBannerThemeData(
      backgroundColor: BauhausColors.yellow,
      surfaceTintColor: Colors.transparent,
      contentTextStyle: TextStyle(color: BauhausColors.ink),
    ),
    dividerColor: BauhausColors.divider,
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return BauhausColors.red;
        }
        return BauhausColors.borderSubtle;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return BauhausColors.red.withValues(alpha: 0.35);
        }
        return BauhausColors.canvas;
      }),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: GoogleFonts.sourceSans3(color: BauhausColors.ink),
    ),
  );
}
