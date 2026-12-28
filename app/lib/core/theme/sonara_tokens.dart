import 'package:flutter/material.dart';

enum SonaraBrightnessMode { auto, light, dark, amoled }

enum SonaraColorPreset {
  warmPaper,
  calmTide,
  freshMint,
  neutral,
  appleCrimson,
  violetPulse,
  rosePetal,
  emeraldNight,
  cobaltSky,
  amberGold,
}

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

      case SonaraColorPreset.appleCrimson:
        if (isAmoled) {
          return const SonaraPalette(
            canvas: Color(0xFF000000),
            surface: Color(0xFF171216),
            textPrimary: Color(0xFFFFFFFF),
            textSecondary: Color(0xFFA89EA6),
            accent: Color(0xFFFA2D48),
            border: Color(0xFF2C2228),
            brightness: Brightness.dark,
          );
        }
        if (isDark) {
          return const SonaraPalette(
            canvas: Color(0xFF110F13),
            surface: Color(0xFF1C1820),
            textPrimary: Color(0xFFF9F7FA),
            textSecondary: Color(0xFFA9A0B0),
            accent: Color(0xFFFA2D48),
            border: Color(0xFF2E2633),
            brightness: Brightness.dark,
          );
        }
        return const SonaraPalette(
          canvas: Color(0xFFFCFAFB),
          surface: Color(0xFFFFFFFF),
          textPrimary: Color(0xFF141118),
          textSecondary: Color(0xFF635C6B),
          accent: Color(0xFFFA243C),
          border: Color(0xFFECE4E8),
          brightness: Brightness.light,
        );

      case SonaraColorPreset.violetPulse:
        if (isAmoled) {
          return const SonaraPalette(
            canvas: Color(0xFF000000),
            surface: Color(0xFF17132B),
            textPrimary: Color(0xFFF6F3FF),
            textSecondary: Color(0xFFA9A0CE),
            accent: Color(0xFF8B6BFF),
            border: Color(0xFF2D2552),
            brightness: Brightness.dark,
          );
        }
        if (isDark) {
          return const SonaraPalette(
            canvas: Color(0xFF1A1438),
            surface: Color(0xFF261E4F),
            textPrimary: Color(0xFFF7F5FF),
            textSecondary: Color(0xFFB5ACDA),
            accent: Color(0xFF9172FF),
            border: Color(0xFF3A2F6E),
            brightness: Brightness.dark,
          );
        }
        return const SonaraPalette(
          canvas: Color(0xFFF3F0FF),
          surface: Color(0xFFFFFFFF),
          textPrimary: Color(0xFF1E1642),
          textSecondary: Color(0xFF5D5382),
          accent: Color(0xFF6D4AFF),
          border: Color(0xFFDFD7FA),
          brightness: Brightness.light,
        );

      case SonaraColorPreset.rosePetal:
        if (isAmoled) {
          return const SonaraPalette(
            canvas: Color(0xFF000000),
            surface: Color(0xFF1C1218),
            textPrimary: Color(0xFFFFF4F7),
            textSecondary: Color(0xFFB99BA6),
            accent: Color(0xFFFF5C8A),
            border: Color(0xFF33202B),
            brightness: Brightness.dark,
          );
        }
        if (isDark) {
          return const SonaraPalette(
            canvas: Color(0xFF181118),
            surface: Color(0xFF241A24),
            textPrimary: Color(0xFFFFF4F7),
            textSecondary: Color(0xFFBD9EAD),
            accent: Color(0xFFFF5C8A),
            border: Color(0xFF392838),
            brightness: Brightness.dark,
          );
        }
        return const SonaraPalette(
          canvas: Color(0xFFFFF5F8),
          surface: Color(0xFFFFFFFF),
          textPrimary: Color(0xFF3A1624),
          textSecondary: Color(0xFF7A5161),
          accent: Color(0xFFE11D64),
          border: Color(0xFFF5D8E2),
          brightness: Brightness.light,
        );

      case SonaraColorPreset.emeraldNight:
        if (isAmoled) {
          return const SonaraPalette(
            canvas: Color(0xFF000000),
            surface: Color(0xFF0F1B17),
            textPrimary: Color(0xFFECFFF7),
            textSecondary: Color(0xFF90B8A8),
            accent: Color(0xFF22E58B),
            border: Color(0xFF1D352B),
            brightness: Brightness.dark,
          );
        }
        if (isDark) {
          return const SonaraPalette(
            canvas: Color(0xFF0C1814),
            surface: Color(0xFF13251F),
            textPrimary: Color(0xFFECFFF7),
            textSecondary: Color(0xFF94BBA9),
            accent: Color(0xFF22E58B),
            border: Color(0xFF203C32),
            brightness: Brightness.dark,
          );
        }
        return const SonaraPalette(
          canvas: Color(0xFFF0FBF6),
          surface: Color(0xFFFFFFFF),
          textPrimary: Color(0xFF0E3828),
          textSecondary: Color(0xFF477261),
          accent: Color(0xFF059669),
          border: Color(0xFFCAEBD9),
          brightness: Brightness.light,
        );

      case SonaraColorPreset.cobaltSky:
        if (isAmoled) {
          return const SonaraPalette(
            canvas: Color(0xFF000000),
            surface: Color(0xFF101726),
            textPrimary: Color(0xFFF0F6FF),
            textSecondary: Color(0xFF97ABC9),
            accent: Color(0xFF4F93FF),
            border: Color(0xFF202E4A),
            brightness: Brightness.dark,
          );
        }
        if (isDark) {
          return const SonaraPalette(
            canvas: Color(0xFF0E1526),
            surface: Color(0xFF162138),
            textPrimary: Color(0xFFF0F6FF),
            textSecondary: Color(0xFF9AAECC),
            accent: Color(0xFF4F93FF),
            border: Color(0xFF253559),
            brightness: Brightness.dark,
          );
        }
        return const SonaraPalette(
          canvas: Color(0xFFF0F6FF),
          surface: Color(0xFFFFFFFF),
          textPrimary: Color(0xFF13284D),
          textSecondary: Color(0xFF4E658C),
          accent: Color(0xFF2563EB),
          border: Color(0xFFD2E2FC),
          brightness: Brightness.light,
        );

      case SonaraColorPreset.amberGold:
        if (isAmoled) {
          return const SonaraPalette(
            canvas: Color(0xFF000000),
            surface: Color(0xFF1B160E),
            textPrimary: Color(0xFFFFF8EC),
            textSecondary: Color(0xFFBFA98A),
            accent: Color(0xFFFFB52E),
            border: Color(0xFF332919),
            brightness: Brightness.dark,
          );
        }
        if (isDark) {
          return const SonaraPalette(
            canvas: Color(0xFF18130D),
            surface: Color(0xFF241C13),
            textPrimary: Color(0xFFFFF8EC),
            textSecondary: Color(0xFFC2AC8E),
            accent: Color(0xFFFFB52E),
            border: Color(0xFF3B2E1E),
            brightness: Brightness.dark,
          );
        }
        return const SonaraPalette(
          canvas: Color(0xFFFFF9EE),
          surface: Color(0xFFFFFFFF),
          textPrimary: Color(0xFF3B280D),
          textSecondary: Color(0xFF7D6440),
          accent: Color(0xFFD97706),
          border: Color(0xFFF3E2C4),
          brightness: Brightness.light,
        );
    }
  }
}

Color presetSwatchColor(SonaraColorPreset preset) {
  switch (preset) {
    case SonaraColorPreset.warmPaper:
      return const Color(0xFFFF7A1A);
    case SonaraColorPreset.calmTide:
      return const Color(0xFF169E74);
    case SonaraColorPreset.freshMint:
      return const Color(0xFFFFA62B);
    case SonaraColorPreset.neutral:
      return const Color(0xFF64748B);
    case SonaraColorPreset.appleCrimson:
      return const Color(0xFFFA243C);
    case SonaraColorPreset.violetPulse:
      return const Color(0xFF7C5CFF);
    case SonaraColorPreset.rosePetal:
      return const Color(0xFFE11D64);
    case SonaraColorPreset.emeraldNight:
      return const Color(0xFF10B981);
    case SonaraColorPreset.cobaltSky:
      return const Color(0xFF3B82F6);
    case SonaraColorPreset.amberGold:
      return const Color(0xFFF59E0B);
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
    case SonaraColorPreset.appleCrimson:
      return 'Crimson';
    case SonaraColorPreset.violetPulse:
      return 'Violet';
    case SonaraColorPreset.rosePetal:
      return 'Rose';
    case SonaraColorPreset.emeraldNight:
      return 'Zamrud';
    case SonaraColorPreset.cobaltSky:
      return 'Kobalt';
    case SonaraColorPreset.amberGold:
      return 'Senja Emas';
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
