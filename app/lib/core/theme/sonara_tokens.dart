import 'package:flutter/material.dart';

enum SonaraBrightnessMode { auto, light, dark, amoled }

enum SonaraColorPreset { warmPaper, calmTide, freshMint, neutral }

enum SonaraCoverGlow { off, subtle, full }

Color alphaColor(Color c, double opacity) {
  final a = (opacity.clamp(0.0, 1.0) * 255).round();
  return c.withAlpha(a);
}

class SonaraPalette {
  final Color canvas;
  final Color surface;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color border;
  final Brightness brightness;

  const SonaraPalette({
    required this.canvas,
    required this.surface,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.border,
    required this.brightness,
  });

  static SonaraPalette resolve({
    required SonaraColorPreset preset,
    required SonaraBrightnessMode mode,
    required Brightness systemBrightness,
  }) {
    final bool isAmoled = mode == SonaraBrightnessMode.amoled;
    final bool isDark = isAmoled ||
        mode == SonaraBrightnessMode.dark ||
        (mode == SonaraBrightnessMode.auto &&
            systemBrightness == Brightness.dark);

    switch (preset) {
      case SonaraColorPreset.warmPaper:
        if (isAmoled) {
          return const SonaraPalette(
            canvas: Color(0xFF000000),
            surface: Color(0xFF10131F),
            textPrimary: Color(0xFFF7F2EA),
            textSecondary: Color(0xFF9CA5BA),
            accent: Color(0xFFFF8C38),
            border: Color(0xFF23283B),
            brightness: Brightness.dark,
          );
        }
        if (isDark) {
          return const SonaraPalette(
            canvas: Color(0xFF101422),
            surface: Color(0xFF181E32),
            textPrimary: Color(0xFFF3EFE8),
            textSecondary: Color(0xFFA7B0C5),
            accent: Color(0xFFFF8C38),
            border: Color(0xFF26304B),
            brightness: Brightness.dark,
          );
        }
        return const SonaraPalette(
          canvas: Color(0xFFF7F2EA),
          surface: Color(0xFFFFFDF9),
          textPrimary: Color(0xFF1C2B5A),
          textSecondary: Color(0xFF526080),
          accent: Color(0xFFFF7A1A),
          border: Color(0xFFE5DDD0),
          brightness: Brightness.light,
        );

      case SonaraColorPreset.calmTide:
        if (isAmoled) {
          return const SonaraPalette(
            canvas: Color(0xFF000000),
            surface: Color(0xFF0E1924),
            textPrimary: Color(0xFFE6F0FA),
            textSecondary: Color(0xFF92ACC4),
            accent: Color(0xFF2FD3A0),
            border: Color(0xFF1C3042),
            brightness: Brightness.dark,
          );
        }
        if (isDark) {
          return const SonaraPalette(
            canvas: Color(0xFF0B1520),
            surface: Color(0xFF132233),
            textPrimary: Color(0xFFE6F0FA),
            textSecondary: Color(0xFF96B0C9),
            accent: Color(0xFF2FD3A0),
            border: Color(0xFF21374F),
            brightness: Brightness.dark,
          );
        }
        return const SonaraPalette(
          canvas: Color(0xFFE6F0FA),
          surface: Color(0xFFF7FBFF),
          textPrimary: Color(0xFF174A7C),
          textSecondary: Color(0xFF4A6B8A),
          accent: Color(0xFF169E74),
          border: Color(0xFFCDE0F2),
          brightness: Brightness.light,
        );

      case SonaraColorPreset.freshMint:
        if (isAmoled) {
          return const SonaraPalette(
            canvas: Color(0xFF000000),
            surface: Color(0xFF151123),
            textPrimary: Color(0xFFEAF7F1),
            textSecondary: Color(0xFFA59BBF),
            accent: Color(0xFFFFA62B),
            border: Color(0xFF2B2242),
            brightness: Brightness.dark,
          );
        }
        if (isDark) {
          return const SonaraPalette(
            canvas: Color(0xFF120E1D),
            surface: Color(0xFF1C162E),
            textPrimary: Color(0xFFEAF7F1),
            textSecondary: Color(0xFFAEA4C7),
            accent: Color(0xFFFFA62B),
            border: Color(0xFF32284E),
            brightness: Brightness.dark,
          );
        }
        return const SonaraPalette(
          canvas: Color(0xFFDDF5EA),
          surface: Color(0xFFF4FCF8),
          textPrimary: Color(0xFF4B2A8C),
          textSecondary: Color(0xFF5F4A87),
          accent: Color(0xFFD97A00),
          border: Color(0xFFC2E7D6),
          brightness: Brightness.light,
        );

      case SonaraColorPreset.neutral:
        if (isAmoled) {
          return const SonaraPalette(
            canvas: Color(0xFF000000),
            surface: Color(0xFF12141A),
            textPrimary: Color(0xFFFFFFFF),
            textSecondary: Color(0xFF9CA3AF),
            accent: Color(0xFFFF8C38),
            border: Color(0xFF242833),
            brightness: Brightness.dark,
          );
        }
        if (isDark) {
          return const SonaraPalette(
            canvas: Color(0xFF111318),
            surface: Color(0xFF1A1D24),
            textPrimary: Color(0xFFF3F4F6),
            textSecondary: Color(0xFF9CA3AF),
            accent: Color(0xFFFF8C38),
            border: Color(0xFF2B303B),
            brightness: Brightness.dark,
          );
        }
        return const SonaraPalette(
          canvas: Color(0xFFF8F9FA),
          surface: Color(0xFFFFFFFF),
          textPrimary: Color(0xFF111827),
          textSecondary: Color(0xFF5B6475),
          accent: Color(0xFF1C2B5A),
          border: Color(0xFFE5E7EB),
          brightness: Brightness.light,
        );
    }
  }
}

String presetLabel(SonaraColorPreset preset) {
  switch (preset) {
    case SonaraColorPreset.warmPaper:
      return 'Warm Paper';
    case SonaraColorPreset.calmTide:
      return 'Calm Tide';
    case SonaraColorPreset.freshMint:
      return 'Fresh Mint';
    case SonaraColorPreset.neutral:
      return 'Netral';
  }
}

String brightnessLabel(SonaraBrightnessMode mode) {
  switch (mode) {
    case SonaraBrightnessMode.auto:
      return 'Otomatis';
    case SonaraBrightnessMode.light:
      return 'Terang';
    case SonaraBrightnessMode.dark:
      return 'Gelap';
    case SonaraBrightnessMode.amoled:
      return 'AMOLED';
  }
}
