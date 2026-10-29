import 'package:flutter/material.dart';

/// Commercial kitchen high-contrast color palette and typography constants.
class KitchenTheme {
  KitchenTheme._();

  // Dark palette surfaces
  static const Color background = Color(0xFF0F172A); // Slate 900
  static const Color cardSurface = Color(0xFF1E293B); // Slate 800
  static const Color cardBorder = Color(0xFF334155); // Slate 700
  static const Color pillBackground = Color(0xFF334155); // Slate 700
  static const Color headerSurface = Color(0xFF1E293B); // Slate 800

  // Urgency indicator colors
  static const Color normalGreen = Color(0xFF10B981); // Emerald 500
  static const Color warningAmber = Color(0xFFF59E0B); // Amber 500
  static const Color criticalRed = Color(0xFFEF4444); // Crimson Red 500
  static const Color criticalTint = Color(0xFF38181C); // Deep red tint surface

  // Special request warning banner
  static const Color specialRequestBackground = Color(0xFF451A03); // Dark amber tint
  static const Color specialRequestBorder = Color(0xFFF59E0B); // Amber
  static const Color specialRequestText = Color(0xFFFEF3C7); // Warm amber text

  // Typography
  static const Color textPrimary = Color(0xFFF8FAFC); // White / Slate 50
  static const Color textSecondary = Color(0xFFE2E8F0); // Off-white / Slate 200
  static const Color textMuted = Color(0xFF94A3B8); // Slate 400
}
