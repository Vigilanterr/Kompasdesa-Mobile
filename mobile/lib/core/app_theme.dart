import 'package:flutter/material.dart';

class AppTheme {
  static const green = Color(0xFF176B45);
  static const darkGreen = Color(0xFF104B34);
  static const orange = Color(0xFFE99A43);
  static const background = Color(0xFFF6F8F5);

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green),
    appBarTheme: const AppBarTheme(
      backgroundColor: background, foregroundColor: darkGreen, elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
      backgroundColor: green, foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    )),
  );
}
