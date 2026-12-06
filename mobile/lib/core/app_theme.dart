import 'package:flutter/material.dart';

class AppTheme {
  static const primary = Color(0xFF025246);
  static const primaryDark = Color(0xFF013A32);
  static const primarySoft = Color(0xFFF0F7F5);
  static const primaryAvatar = Color(0xFFEAF4F1);
  static const secondary = Color(0xFF06B6D4);
  static const darkGreen = Color(0xFF1B4332);
  static const gold = Color(0xFFD7BE44);
  static const background = Color(0xFFFFFFFF);
  static const softBackground = Color(0xFFF6F8F5);
  static const textPrimary = Color(0xFF202722);
  static const textSecondary = Color(0xFF758078);
  static const border = Color(0xFFE6EBE7);
  static const lowStockThreshold = 10;

  static const radius = BorderRadius.all(Radius.circular(14));
  static const cardRadius = BorderRadius.all(Radius.circular(16));

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: softBackground,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: gold,
      surface: background,
      error: const Color(0xFFC0392B),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: background,
      foregroundColor: darkGreen,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: darkGreen,
      ),
      iconTheme: IconThemeData(color: darkGreen),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: background,
      indicatorColor: Color(0x1A025246),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: background,
      hintStyle: const TextStyle(color: textSecondary, fontSize: 14),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: Color(0xFFC0392B)),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(50),
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: border),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: primary),
    ),
    cardTheme: CardThemeData(
      color: background,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(borderRadius: cardRadius),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: softBackground,
      side: const BorderSide(color: border),
      shape: const RoundedRectangleBorder(borderRadius: radius),
      labelStyle: const TextStyle(fontSize: 12, color: textPrimary),
    ),
    dividerTheme: const DividerThemeData(color: border, space: 1, thickness: 1),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
  );
}
