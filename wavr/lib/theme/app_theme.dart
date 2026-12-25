import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  // ── Core Palette ──────────────────────────────────────────────
  static const Color bg = Color(0xFF080808);
  static const Color bg1 = Color(0xFF0F0F0F);
  static const Color bg2 = Color(0xFF161616);
  static const Color bg3 = Color(0xFF1C1C1C);
  static const Color bg4 = Color(0xFF242424);
  static const Color bg5 = Color(0xFF2C2C2C);

  static const Color crimson = Color(0xFFCC1122);
  static const Color crimsonDark = Color(0xFF9B0D1A);
  static const Color crimsonBright = Color(0xFFE8192C);
  static const Color crimsonGlow = Color(0x33CC1122);
  static const Color crimsonSoft = Color(0x1ACC1122);

  static const Color t1 = Color(0xFFF2F2F2);
  static const Color t2 = Color(0xFFAAAAAA);
  static const Color t3 = Color(0xFF666666);
  static const Color t4 = Color(0xFF3A3A3A);

  static const Color border = Color(0xFF282828);
  static const Color borderSoft = Color(0xFF1E1E1E);

  // ── Material Theme ─────────────────────────────────────────────
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    colorScheme: const ColorScheme.dark(
      surface: bg1,
      primary: crimson,
      secondary: crimsonBright,
      onPrimary: t1,
      onSurface: t1,
      outline: border,
    ),
    fontFamily: 'SpaceGrotesk',
    appBarTheme: const AppBarTheme(
      backgroundColor: bg,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: bg1,
      selectedItemColor: crimson,
      unselectedItemColor: t3,
      showSelectedLabels: true,
      showUnselectedLabels: true,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: bg1,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: border,
      thickness: 1,
      space: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: bg2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: crimson, width: 1.5),
      ),
      hintStyle: const TextStyle(color: t3, fontSize: 14),
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          color: t1,
          letterSpacing: -0.5),
      displayMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: t1,
          letterSpacing: -0.3),
      headlineLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: t1,
          letterSpacing: -0.2),
      headlineMedium: TextStyle(
          fontSize: 18, fontWeight: FontWeight.w700, color: t1),
      titleLarge: TextStyle(
          fontSize: 16, fontWeight: FontWeight.w600, color: t1),
      titleMedium: TextStyle(
          fontSize: 14, fontWeight: FontWeight.w600, color: t1),
      titleSmall: TextStyle(
          fontSize: 13, fontWeight: FontWeight.w500, color: t2),
      bodyLarge: TextStyle(fontSize: 15, color: t1),
      bodyMedium: TextStyle(fontSize: 14, color: t2),
      bodySmall: TextStyle(fontSize: 12, color: t3),
      labelLarge: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: t2,
          letterSpacing: 0.5),
    ),
  );
}
