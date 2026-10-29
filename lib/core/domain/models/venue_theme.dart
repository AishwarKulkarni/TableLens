import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Preset color option for venue branding.
class VenueThemePreset {
  final String name;
  final String hexCode;
  final String mood;

  const VenueThemePreset({
    required this.name,
    required this.hexCode,
    required this.mood,
  });

  Color get color => VenueTheme.parseHexColor(hexCode);
}

/// Domain model representing venue white-label theming configuration.
class VenueTheme {
  static const String defaultPrimaryHex = '#FF5722';
  static final RegExp _hexRegex = RegExp(r'^#[0-9A-Fa-f]{6}$');

  /// Curated restaurant color presets.
  static const List<VenueThemePreset> curatedPresets = [
    VenueThemePreset(
      name: 'Warm Coral',
      hexCode: '#FF5722',
      mood: 'Vibrant, energetic, contemporary dining / street food',
    ),
    VenueThemePreset(
      name: 'Bistro Crimson',
      hexCode: '#DC2626',
      mood: 'Classic Italian, steakhouses, pizzerias',
    ),
    VenueThemePreset(
      name: 'Saffron Gold',
      hexCode: '#F59E0B',
      mood: 'Warm Indian, artisanal bakery, Mediterranean',
    ),
    VenueThemePreset(
      name: 'Botanical Emerald',
      hexCode: '#059669',
      mood: 'Plant-based, farm-to-table, health cafés',
    ),
    VenueThemePreset(
      name: 'Rustic Terracotta',
      hexCode: '#C2410C',
      mood: 'Mexican, wood-fired culinary, tapas',
    ),
    VenueThemePreset(
      name: 'Ocean Teal',
      hexCode: '#0D9488',
      mood: 'Seafood, coastal dining, sushi bars',
    ),
    VenueThemePreset(
      name: 'Espresso Bronze',
      hexCode: '#78350F',
      mood: 'Specialty coffee roasters, dessert lounges',
    ),
    VenueThemePreset(
      name: 'Midnight Luxe',
      hexCode: '#4F46E5',
      mood: 'Modern lounge, upscale cocktail bars',
    ),
  ];

  final String primaryColorHex;
  final Color primaryColor;
  final Color onPrimary;
  final double luminance;
  final String? logoPath;
  final String? logoUrl;

  VenueTheme({
    String? primaryColorHex,
    this.logoPath,
    this.logoUrl,
  })  : primaryColorHex = (primaryColorHex != null && isValidHex(primaryColorHex))
            ? primaryColorHex
            : defaultPrimaryHex,
        primaryColor = parseHexColor(
          (primaryColorHex != null && isValidHex(primaryColorHex))
              ? primaryColorHex
              : defaultPrimaryHex,
        ),
        luminance = computeLuminance(
          parseHexColor(
            (primaryColorHex != null && isValidHex(primaryColorHex))
                ? primaryColorHex
                : defaultPrimaryHex,
          ),
        ),
        onPrimary = computeAccessibleOnColor(
          parseHexColor(
            (primaryColorHex != null && isValidHex(primaryColorHex))
                ? primaryColorHex
                : defaultPrimaryHex,
          ),
        );

  /// Default fallback TableLens branding.
  factory VenueTheme.fallback() {
    return VenueTheme(primaryColorHex: defaultPrimaryHex);
  }

  /// Factory constructor parsing from a hex color string.
  factory VenueTheme.fromHex(String hex, {String? logoPath, String? logoUrl}) {
    return VenueTheme(
      primaryColorHex: hex,
      logoPath: logoPath,
      logoUrl: logoUrl,
    );
  }

  /// Deserializes from Supabase `venues.theme` JSONB and resolves CDN logo URL.
  factory VenueTheme.fromJson(Map<String, dynamic>? json, {String? logoCdnUrl}) {
    if (json == null) return VenueTheme.fallback();

    final hexStr = json['primary_color'] as String?;
    final logoPathStr = json['logo_path'] as String?;

    return VenueTheme(
      primaryColorHex: (hexStr != null && isValidHex(hexStr)) ? hexStr : defaultPrimaryHex,
      logoPath: logoPathStr,
      logoUrl: logoCdnUrl,
    );
  }

  /// Serializes to `venues.theme` JSONB format.
  Map<String, dynamic> toJson() {
    return {
      'primary_color': primaryColorHex,
      if (logoPath != null) 'logo_path': logoPath,
    };
  }

  /// Validates a hex string against Postgres constraint `chk_venues_theme_primary_color`.
  static bool isValidHex(String hex) {
    return _hexRegex.hasMatch(hex);
  }

  /// Parses a valid 6-digit hex string into a Flutter [Color].
  static Color parseHexColor(String hex) {
    final clean = hex.replaceAll('#', '');
    return Color(int.parse('FF$clean', radix: 16));
  }

  /// Computes W3C relative luminance according to WCAG 2.1 §1.4.3.
  static double computeLuminance(Color color) {
    double linearize(double channel) {
      return channel <= 0.03928
          ? channel / 12.92
          : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = linearize(color.r);
    final g = linearize(color.g);
    final b = linearize(color.b);

    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  /// Determines accessible text contrast color based on W3C relative luminance.
  /// If luminance > 0.4 -> charcoal `#111827`, otherwise pure white `#FFFFFF`.
  static Color computeAccessibleOnColor(Color background) {
    final lum = computeLuminance(background);
    return lum > 0.4 ? const Color(0xFF111827) : const Color(0xFFFFFFFF);
  }

  VenueTheme copyWith({
    String? primaryColorHex,
    String? logoPath,
    String? logoUrl,
    bool clearLogo = false,
  }) {
    return VenueTheme(
      primaryColorHex: primaryColorHex ?? this.primaryColorHex,
      logoPath: clearLogo ? null : (logoPath ?? this.logoPath),
      logoUrl: clearLogo ? null : (logoUrl ?? this.logoUrl),
    );
  }
}
