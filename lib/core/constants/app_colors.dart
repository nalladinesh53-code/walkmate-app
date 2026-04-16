import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // 🔥 BRAND (Premium Green)
  static const Color primary = Color(0xFF16A34A);
  static const Color primaryDark = Color(0xFF15803D);
  static const Color primaryLight = Color(0xFF4ADE80);
  static const Color primarySurface = Color(0xFFDCFCE7);

  // 🔥 BACKGROUND (CLEAN WHITE UI)
  static const Color bgDark = Color(0xFFF9FAFB);     // main bg
  static const Color bgCard = Color(0xFFFFFFFF);     // cards
  static const Color bgSurface = Color(0xFFF1F5F9);  // subtle sections

  // 🔥 TEXT (HIGH CONTRAST)
  static const Color textPrimary = Color(0xFF111827);   // strong black
  static const Color textSecondary = Color(0xFF6B7280); // grey
  static const Color textMuted = Color(0xFF9CA3AF);     // light grey

  // 🔥 BORDER
  static const Color primaryBorder = Color(0xFFE5E7EB);

  // 🔥 STATUS COLORS
  static const Color calories = Color(0xFFF97316); // orange
  static const Color amber = Color(0xFFF59E0B);
  static const Color success = Color(0xFF22C55E);
  static const Color error = Color(0xFFEF4444);

  // 🔥 GRADIENT (PREMIUM BUTTON)
  static const List<Color> primaryGradient = [
    Color(0xFF16A34A),
    Color(0xFF4ADE80),
  ];

  // 🔥 RING COLOR (IMPORTANT FIX)
  static const Color progressBg = Color(0xFFE5E7EB);
  static const Color progressFg = Color(0xFF16A34A);

  // 🔥 SHADOW
  static const Color shadow = Color(0x14000000);
}