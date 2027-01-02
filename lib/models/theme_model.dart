import 'package:flutter/material.dart';

enum SurfaceStyle {
  frostedGlass('Premium Frosted Glass'),
  solidGradient('Solid Color + Gradient');

  final String label;
  const SurfaceStyle(this.label);
}

class ColorPreset {
  final String name;
  final Color color;
  final bool isLight;

  const ColorPreset(this.name, this.color, {this.isLight = false});
}

/// 14 Primary Color Theme Presets
const List<ColorPreset> kPrimaryColorPresets = [
  ColorPreset('Obsidian Black', Color(0xFF0A0B0E)),
  ColorPreset('Midnight Blue', Color(0xFF0C1222)),
  ColorPreset('Deep Navy', Color(0xFF0E172A)),
  ColorPreset('Burgundy', Color(0xFF230C15)),
  ColorPreset('Velvet Wine', Color(0xFF2A0F1D)),
  ColorPreset('Charcoal Slate', Color(0xFF1A1E24)),
  ColorPreset('Warm Espresso', Color(0xFF1E1612)),
  ColorPreset('Forest Pine', Color(0xFF0E1D17)),
  ColorPreset('Deep Emerald', Color(0xFF0A211B)),
  ColorPreset('Royal Plum', Color(0xFF1E1029)),
  ColorPreset('Cosmic Indigo', Color(0xFF13112B)),
  ColorPreset('Graphite', Color(0xFF202226)),
  ColorPreset('Soft Mist', Color(0xFFEEF1F5), isLight: true),
  ColorPreset('Snow White', Color(0xFFFAFAFC), isLight: true),
];

/// 15 Accent Color Presets
const List<ColorPreset> kAccentColorPresets = [
  ColorPreset('Spotify Green', Color(0xFF1DB954)),
  ColorPreset('Apple Blue', Color(0xFF0A84FF)),
  ColorPreset('Electric Cyan', Color(0xFF00E5FF)),
  ColorPreset('Ruby Red', Color(0xFFE11D48)),
  ColorPreset('Rose Pink', Color(0xFFF472B6)),
  ColorPreset('Magenta', Color(0xFFD946EF)),
  ColorPreset('Royal Violet', Color(0xFF8B5CF6)),
  ColorPreset('Lavender', Color(0xFFA78BFA)),
  ColorPreset('Warm Amber', Color(0xFFF59E0B)),
  ColorPreset('Sunset Orange', Color(0xFFFF6B35)),
  ColorPreset('Champagne Gold', Color(0xFFE2C07A)),
  ColorPreset('Mint Teal', Color(0xFF2DD4BF)),
  ColorPreset('Emerald', Color(0xFF10B981)),
  ColorPreset('Crimson', Color(0xFFDC2626)),
  ColorPreset('Coral', Color(0xFFFB7185)),
];

@immutable
class ThemeSettings {
  final Color primaryColor;
  final Color accentColor;
  final bool adaptiveAlbumColor;
  final SurfaceStyle surfaceStyle;

  const ThemeSettings({
    this.primaryColor = const Color(0xFF0A0B0E),
    this.accentColor = const Color(0xFF8B5CF6),
    this.adaptiveAlbumColor = false,
    this.surfaceStyle = SurfaceStyle.solidGradient,
  });

  bool get isLight => primaryColor.computeLuminance() > 0.55;

  Color get textColor => isLight ? const Color(0xFF121318) : Colors.white;
  Color get mutedTextColor =>
      isLight ? const Color(0xFF525866) : Colors.white.withOpacity(0.66);

  ThemeSettings copyWith({
    Color? primaryColor,
    Color? accentColor,
    bool? adaptiveAlbumColor,
    SurfaceStyle? surfaceStyle,
  }) {
    return ThemeSettings(
      primaryColor: primaryColor ?? this.primaryColor,
      accentColor: accentColor ?? this.accentColor,
      adaptiveAlbumColor: adaptiveAlbumColor ?? this.adaptiveAlbumColor,
      surfaceStyle: surfaceStyle ?? this.surfaceStyle,
    );
  }

  Map<String, dynamic> toJson() => {
        'primaryColor': primaryColor.value,
        'accentColor': accentColor.value,
        'adaptiveAlbumColor': adaptiveAlbumColor,
        'surfaceStyle': surfaceStyle.name,
      };

  factory ThemeSettings.fromJson(Map<String, dynamic> json) => ThemeSettings(
        primaryColor: Color((json['primaryColor'] as num?)?.toInt() ?? 0xFF0A0B0E),
        accentColor: Color((json['accentColor'] as num?)?.toInt() ?? 0xFF8B5CF6),
        adaptiveAlbumColor: json['adaptiveAlbumColor'] as bool? ?? false,
        surfaceStyle: SurfaceStyle.values.firstWhere(
          (s) => s.name == json['surfaceStyle'],
          orElse: () => SurfaceStyle.solidGradient,
        ),
      );

  @override
  bool operator ==(Object other) =>
      other is ThemeSettings &&
      other.primaryColor.value == primaryColor.value &&
      other.accentColor.value == accentColor.value &&
      other.adaptiveAlbumColor == adaptiveAlbumColor &&
      other.surfaceStyle == surfaceStyle;

  @override
  int get hashCode =>
      Object.hash(primaryColor.value, accentColor.value, adaptiveAlbumColor, surfaceStyle);
}
