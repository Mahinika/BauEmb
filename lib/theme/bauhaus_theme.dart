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

  /// Lagerstatus (kontrast mot vit och canvas).
  static const statusOk = Color(0xFF1B6B2E);
  static const statusUnder = Color(0xFFB45309);
  static const statusOver = Color(0xFF1D4ED8);
  static const statusUnknown = Color(0xFF737373);
}

abstract final class BauhausSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
}

abstract final class BauhausRadius {
  static const sm = BorderRadius.all(Radius.circular(4));
}

const _buttonRadius = BauhausRadius.sm;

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
        borderSide: const BorderSide(color: BauhausColors.ink, width: 2),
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
        fontSize: 15,
      ),
      // Hela chippen ska gå att träffa med handskar: 48 dp träffyta även om
      // den synliga ytan är mindre.
      materialTapTargetSize: MaterialTapTargetSize.padded,
      padding: const EdgeInsets.symmetric(
        horizontal: BauhausSpacing.sm,
        vertical: BauhausSpacing.xs,
      ),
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
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: BauhausColors.yellow,
      surfaceTintColor: Colors.transparent,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return GoogleFonts.sourceSans3(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          color: BauhausColors.ink,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? BauhausColors.ink : BauhausColors.muted,
          size: 24,
        );
      }),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: _buttonRadius),
      titleTextStyle: GoogleFonts.sourceSans3(
        color: BauhausColors.ink,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
      contentTextStyle: GoogleFonts.sourceSans3(
        color: BauhausColors.ink,
        fontSize: 16,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: _buttonRadius,
        side: const BorderSide(color: BauhausColors.divider),
      ),
      margin: EdgeInsets.zero,
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: BauhausSpacing.md,
        vertical: BauhausSpacing.xs,
      ),
      titleTextStyle: GoogleFonts.sourceSans3(
        color: BauhausColors.ink,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      subtitleTextStyle: GoogleFonts.sourceSans3(
        color: BauhausColors.muted,
        fontSize: 14,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: _buttonRadius),
      textStyle: GoogleFonts.sourceSans3(color: BauhausColors.ink),
    ),
  );
}
