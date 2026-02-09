import 'package:flutter/material.dart';

class AppColors {
  // 微信风格配色
  static const chatBg = Color(0xFFEDEDED);
  static const headerBg = Color(0xFFEDEDED);
  static const userBubble = Color(0xFF95EC69);
  static const aiBubble = Color(0xFFFFFFFF);
  static const userText = Color(0xFF000000);
  static const aiText = Color(0xFF000000);
  static const inputBarBg = Color(0xFFF7F7F7);
  static const inputBorder = Color(0xFFDDDDDD);
  static const hintText = Color(0xFF999999);
  static const timeText = Color(0xFFB2B2B2);
  static const voiceWave = Color(0xFF5B5B5B);

  // 品牌色
  static const deepNavy = Color(0xFF1a2332);
  static const teal = Color(0xFF2d8b8b);
  static const seafoam = Color(0xFFa8dadc);
  static const cream = Color(0xFFF1faee);
  static const white = Color(0xFFFFFFFF);
  static const error = Color(0xFFe63946);
  static const darkText = Color(0xFF1a2332);
  static const lightText = Color(0xFFa8dadc);
}

class AppTheme {
  static ThemeData get theme => ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.chatBg,
        primaryColor: AppColors.teal,
        colorScheme: const ColorScheme.light(
          primary: AppColors.teal,
          secondary: AppColors.seafoam,
          surface: AppColors.chatBg,
          error: AppColors.error,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.headerBg,
          foregroundColor: Color(0xFF333333),
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Color(0xFF333333),
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
          iconTheme: IconThemeData(color: Color(0xFF333333)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.teal,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.inputBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.inputBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.teal, width: 2),
          ),
          labelStyle: const TextStyle(color: AppColors.hintText),
          hintStyle: const TextStyle(color: AppColors.hintText),
        ),
      );
}
