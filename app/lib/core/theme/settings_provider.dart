import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sonara_tokens.dart';

class SonaraSettings {
  /// Default backend URL baked at build time via `--dart-define=SONARA_API_URL=...`
  /// (or set directly here before release) so regular users never need to type it.
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'SONARA_API_URL',
    defaultValue: '',
  );
  final SonaraBrightnessMode brightnessMode;
  final SonaraColorPreset colorPreset;
  final SonaraCoverGlow coverGlow;
  final bool dynamicCoverInMusic;
  final double fontScale;
  final int fontWeightIndex; // 0: Tipis, 1: Biasa, 2: Sedang, 3: Tebal

  // Tampilan & Navigasi
  final bool collapseBarOnScroll;
  final bool glassMiniPlayer;
  final bool showReffMarker;
  final bool iosStyleMotion;
  final bool deskAmbientClock;

  // Lirik
  final String lyricsStyle; // 'baris' | 'chat'
  final String lyricsAlign; // 'kiri' | 'tengah' | 'kanan'
  final bool dualSideDuet;
  final bool dimOtherLines;
  final bool lyricsOnCover;
  final bool lyricsOnLockScreen;

  // Dynamic Island (tampil di layar Peta & saat latar belakang)
  final bool dynamicIslandEnabled;
  final String dynamicIslandPreset; // Malam, Siang, Embun, Kristal, Senja
  final bool diRimLight;
  final bool diShowCover;
  final bool diShowEq;
  final bool diDockTop;
  final bool diCoverSpin;
  final bool diSwipeTrack;
  final String diCardStyle; // Kartu, Mengambang, Minimal
  final double diOffsetY;
  final double diRadiusDp;

  // Peta & RideCheck
  final String mapLayer; // 'dark' | 'standard' | 'satellite'
  final String mapVoice; // 'on' | 'alerts' | 'off'
  final bool mapTraffic;
  final bool rideAutoTrack;

  // Performa (9 saklar efek + hasil Tes Ponsel)
  final bool glassBlur;
  final bool glassLens;
  final bool lyricsLineBlur;
  final bool animatedCover;
  final bool smoothAnimations;
  final bool highRefreshRate;
  final bool highImageQuality;
  final bool preloadScreens;
  final String exportVideoQuality; // '720p' | '1080p'
  final String lastBenchmarkResult;

  // Pemutaran & Umum
  final String audioQuality; // Hemat, Seimbang, Jernih, Hi-Fi, Kustom
  final bool autoMixEnabled;
  final bool prioritizeUsbDac;
  final bool smartShuffle;
  final bool keepPlayingWhenClosed;
  final bool hideExplicit;
  final bool savePlayHistory;
  final String apiBaseUrl;

  const SonaraSettings({
    this.brightnessMode = SonaraBrightnessMode.auto,
    this.colorPreset = SonaraColorPreset.warmPaper,
    this.coverGlow = SonaraCoverGlow.subtle,
    this.dynamicCoverInMusic = true,
    this.fontScale = 1.0,
    this.fontWeightIndex = 2,
    this.collapseBarOnScroll = true,
    this.glassMiniPlayer = true,
    this.showReffMarker = true,
    this.iosStyleMotion = true,
    this.deskAmbientClock = false,
    this.lyricsStyle = 'baris',
    this.lyricsAlign = 'kiri',
    this.dualSideDuet = true,
    this.dimOtherLines = true,
    this.lyricsOnCover = true,
    this.lyricsOnLockScreen = false,
    this.dynamicIslandEnabled = true,
    this.dynamicIslandPreset = 'Malam',
    this.diRimLight = true,
    this.diShowCover = true,
    this.diShowEq = true,
    this.diDockTop = false,
    this.diCoverSpin = true,
    this.diSwipeTrack = true,
    this.diCardStyle = 'Kartu',
    this.diOffsetY = 0.0,
    this.diRadiusDp = 24.0,
    this.mapLayer = 'dark',
    this.mapVoice = 'on',
    this.mapTraffic = true,
    this.rideAutoTrack = true,
    this.glassBlur = true,
    this.glassLens = true,
    this.lyricsLineBlur = true,
    this.animatedCover = true,
    this.smoothAnimations = true,
    this.highRefreshRate = true,
    this.highImageQuality = true,
    this.preloadScreens = true,
    this.exportVideoQuality = '1080p',
    this.lastBenchmarkResult = 'Belum diuji',
    this.audioQuality = 'Hi-Fi',
    this.autoMixEnabled = true,
    this.prioritizeUsbDac = true,
    this.smartShuffle = true,
    this.keepPlayingWhenClosed = true,
    this.hideExplicit = false,
    this.savePlayHistory = true,
    this.apiBaseUrl = defaultApiBaseUrl,
  });

  int get activeEffectCount {
    int c = 0;
    if (glassBlur) c++;
    if (glassLens) c++;
    if (lyricsLineBlur) c++;
    if (animatedCover) c++;
    if (smoothAnimations) c++;
    if (highRefreshRate) c++;
    if (highImageQuality) c++;
    if (preloadScreens) c++;
    if (exportVideoQuality == '1080p') c++;
    return c;
  }

  SonaraSettings copyWith({
    SonaraBrightnessMode? brightnessMode,
    SonaraColorPreset? colorPreset,
    SonaraCoverGlow? coverGlow,
    bool? dynamicCoverInMusic,
    double? fontScale,
    int? fontWeightIndex,
    bool? collapseBarOnScroll,
    bool? glassMiniPlayer,
    bool? showReffMarker,
    bool? iosStyleMotion,
    bool? deskAmbientClock,
    String? lyricsStyle,
    String? lyricsAlign,
    bool? dualSideDuet,
    bool? dimOtherLines,
    bool? lyricsOnCover,
    bool? lyricsOnLockScreen,
    bool? dynamicIslandEnabled,
    String? dynamicIslandPreset,
    bool? diRimLight,
    bool? diShowCover,
    bool? diShowEq,
    bool? diDockTop,
    bool? diCoverSpin,
    bool? diSwipeTrack,
    String? diCardStyle,
    double? diOffsetY,
    double? diRadiusDp,
    String? mapLayer,
    String? mapVoice,
    bool? mapTraffic,
    bool? rideAutoTrack,
    bool? glassBlur,
    bool? glassLens,
    bool? lyricsLineBlur,
    bool? animatedCover,
    bool? smoothAnimations,
    bool? highRefreshRate,
    bool? highImageQuality,
    bool? preloadScreens,
    String? exportVideoQuality,
    String? lastBenchmarkResult,
    String? audioQuality,
    bool? autoMixEnabled,
    bool? prioritizeUsbDac,
    bool? smartShuffle,
    bool? keepPlayingWhenClosed,
    bool? hideExplicit,
    bool? savePlayHistory,
    String? apiBaseUrl,
  }) {
    return SonaraSettings(
      brightnessMode: brightnessMode ?? this.brightnessMode,
      colorPreset: colorPreset ?? this.colorPreset,
      coverGlow: coverGlow ?? this.coverGlow,
      dynamicCoverInMusic: dynamicCoverInMusic ?? this.dynamicCoverInMusic,
      fontScale: fontScale ?? this.fontScale,
      fontWeightIndex: fontWeightIndex ?? this.fontWeightIndex,
      collapseBarOnScroll: collapseBarOnScroll ?? this.collapseBarOnScroll,
      glassMiniPlayer: glassMiniPlayer ?? this.glassMiniPlayer,
      showReffMarker: showReffMarker ?? this.showReffMarker,
      iosStyleMotion: iosStyleMotion ?? this.iosStyleMotion,
      deskAmbientClock: deskAmbientClock ?? this.deskAmbientClock,
      lyricsStyle: lyricsStyle ?? this.lyricsStyle,
      lyricsAlign: lyricsAlign ?? this.lyricsAlign,
      dualSideDuet: dualSideDuet ?? this.dualSideDuet,
      dimOtherLines: dimOtherLines ?? this.dimOtherLines,
      lyricsOnCover: lyricsOnCover ?? this.lyricsOnCover,
      lyricsOnLockScreen: lyricsOnLockScreen ?? this.lyricsOnLockScreen,
      dynamicIslandEnabled: dynamicIslandEnabled ?? this.dynamicIslandEnabled,
      dynamicIslandPreset: dynamicIslandPreset ?? this.dynamicIslandPreset,
      diRimLight: diRimLight ?? this.diRimLight,
      diShowCover: diShowCover ?? this.diShowCover,
      diShowEq: diShowEq ?? this.diShowEq,
      diDockTop: diDockTop ?? this.diDockTop,
      diCoverSpin: diCoverSpin ?? this.diCoverSpin,
      diSwipeTrack: diSwipeTrack ?? this.diSwipeTrack,
      diCardStyle: diCardStyle ?? this.diCardStyle,
      diOffsetY: diOffsetY ?? this.diOffsetY,
      diRadiusDp: diRadiusDp ?? this.diRadiusDp,
      mapLayer: mapLayer ?? this.mapLayer,
      mapVoice: mapVoice ?? this.mapVoice,
      mapTraffic: mapTraffic ?? this.mapTraffic,
      rideAutoTrack: rideAutoTrack ?? this.rideAutoTrack,
      glassBlur: glassBlur ?? this.glassBlur,
      glassLens: glassLens ?? this.glassLens,
      lyricsLineBlur: lyricsLineBlur ?? this.lyricsLineBlur,
      animatedCover: animatedCover ?? this.animatedCover,
      smoothAnimations: smoothAnimations ?? this.smoothAnimations,
      highRefreshRate: highRefreshRate ?? this.highRefreshRate,
      highImageQuality: highImageQuality ?? this.highImageQuality,
      preloadScreens: preloadScreens ?? this.preloadScreens,
      exportVideoQuality: exportVideoQuality ?? this.exportVideoQuality,
      lastBenchmarkResult: lastBenchmarkResult ?? this.lastBenchmarkResult,
      audioQuality: audioQuality ?? this.audioQuality,
      autoMixEnabled: autoMixEnabled ?? this.autoMixEnabled,
      prioritizeUsbDac: prioritizeUsbDac ?? this.prioritizeUsbDac,
      smartShuffle: smartShuffle ?? this.smartShuffle,
      keepPlayingWhenClosed: keepPlayingWhenClosed ?? this.keepPlayingWhenClosed,
      hideExplicit: hideExplicit ?? this.hideExplicit,
      savePlayHistory: savePlayHistory ?? this.savePlayHistory,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'brightnessMode': brightnessMode.index,
        'colorPreset': colorPreset.index,
        'coverGlow': coverGlow.index,
        'dynamicCoverInMusic': dynamicCoverInMusic,
        'fontScale': fontScale,
        'fontWeightIndex': fontWeightIndex,
        'collapseBarOnScroll': collapseBarOnScroll,
        'glassMiniPlayer': glassMiniPlayer,
        'showReffMarker': showReffMarker,
        'iosStyleMotion': iosStyleMotion,
        'deskAmbientClock': deskAmbientClock,
        'lyricsStyle': lyricsStyle,
        'lyricsAlign': lyricsAlign,
        'dualSideDuet': dualSideDuet,
        'dimOtherLines': dimOtherLines,
        'lyricsOnCover': lyricsOnCover,
        'lyricsOnLockScreen': lyricsOnLockScreen,
        'dynamicIslandEnabled': dynamicIslandEnabled,
        'dynamicIslandPreset': dynamicIslandPreset,
        'diRimLight': diRimLight,
        'diShowCover': diShowCover,
        'diShowEq': diShowEq,
        'diDockTop': diDockTop,
        'diCoverSpin': diCoverSpin,
        'diSwipeTrack': diSwipeTrack,
        'diCardStyle': diCardStyle,
        'diOffsetY': diOffsetY,
        'diRadiusDp': diRadiusDp,
        'mapLayer': mapLayer,
        'mapVoice': mapVoice,
        'mapTraffic': mapTraffic,
        'rideAutoTrack': rideAutoTrack,
        'glassBlur': glassBlur,
        'glassLens': glassLens,
        'lyricsLineBlur': lyricsLineBlur,
        'animatedCover': animatedCover,
        'smoothAnimations': smoothAnimations,
        'highRefreshRate': highRefreshRate,
        'highImageQuality': highImageQuality,
        'preloadScreens': preloadScreens,
        'exportVideoQuality': exportVideoQuality,
        'lastBenchmarkResult': lastBenchmarkResult,
        'audioQuality': audioQuality,
        'autoMixEnabled': autoMixEnabled,
        'prioritizeUsbDac': prioritizeUsbDac,
        'smartShuffle': smartShuffle,
        'keepPlayingWhenClosed': keepPlayingWhenClosed,
        'hideExplicit': hideExplicit,
        'savePlayHistory': savePlayHistory,
        'apiBaseUrl': apiBaseUrl,
      };

  factory SonaraSettings.fromJson(Map<String, dynamic> m) {
    return SonaraSettings(
      brightnessMode: SonaraBrightnessMode.values[
          (m['brightnessMode'] as int? ?? 0)
              .clamp(0, SonaraBrightnessMode.values.length - 1)],
      colorPreset: SonaraColorPreset.values[
          (m['colorPreset'] as int? ?? 0)
              .clamp(0, SonaraColorPreset.values.length - 1)],
      coverGlow: SonaraCoverGlow.values[
          (m['coverGlow'] as int? ?? 1)
              .clamp(0, SonaraCoverGlow.values.length - 1)],
      dynamicCoverInMusic: m['dynamicCoverInMusic'] as bool? ?? true,
      fontScale: (m['fontScale'] as num? ?? 1.0).toDouble(),
      fontWeightIndex: m['fontWeightIndex'] as int? ?? 2,
      collapseBarOnScroll: m['collapseBarOnScroll'] as bool? ?? true,
      glassMiniPlayer: m['glassMiniPlayer'] as bool? ?? true,
      showReffMarker: m['showReffMarker'] as bool? ?? true,
      iosStyleMotion: m['iosStyleMotion'] as bool? ?? true,
      deskAmbientClock: m['deskAmbientClock'] as bool? ?? false,
      lyricsStyle: m['lyricsStyle'] as String? ?? 'baris',
      lyricsAlign: m['lyricsAlign'] as String? ?? 'kiri',
      dualSideDuet: m['dualSideDuet'] as bool? ?? true,
      dimOtherLines: m['dimOtherLines'] as bool? ?? true,
      lyricsOnCover: m['lyricsOnCover'] as bool? ?? true,
      lyricsOnLockScreen: m['lyricsOnLockScreen'] as bool? ?? false,
      dynamicIslandEnabled: m['dynamicIslandEnabled'] as bool? ?? true,
      dynamicIslandPreset: m['dynamicIslandPreset'] as String? ?? 'Malam',
      diRimLight: m['diRimLight'] as bool? ?? true,
      diShowCover: m['diShowCover'] as bool? ?? true,
      diShowEq: m['diShowEq'] as bool? ?? true,
      diDockTop: m['diDockTop'] as bool? ?? false,
      diCoverSpin: m['diCoverSpin'] as bool? ?? true,
      diSwipeTrack: m['diSwipeTrack'] as bool? ?? true,
      diCardStyle: m['diCardStyle'] as String? ?? 'Kartu',
      diOffsetY: (m['diOffsetY'] as num? ?? 0.0).toDouble(),
      diRadiusDp: (m['diRadiusDp'] as num? ?? 24.0).toDouble(),
      mapLayer: m['mapLayer'] as String? ?? 'dark',
      mapVoice: m['mapVoice'] as String? ?? 'on',
      mapTraffic: m['mapTraffic'] as bool? ?? true,
      rideAutoTrack: m['rideAutoTrack'] as bool? ?? true,
      glassBlur: m['glassBlur'] as bool? ?? true,
      glassLens: m['glassLens'] as bool? ?? true,
      lyricsLineBlur: m['lyricsLineBlur'] as bool? ?? true,
      animatedCover: m['animatedCover'] as bool? ?? true,
      smoothAnimations: m['smoothAnimations'] as bool? ?? true,
      highRefreshRate: m['highRefreshRate'] as bool? ?? true,
      highImageQuality: m['highImageQuality'] as bool? ?? true,
      preloadScreens: m['preloadScreens'] as bool? ?? true,
      exportVideoQuality: m['exportVideoQuality'] as String? ?? '1080p',
      lastBenchmarkResult: m['lastBenchmarkResult'] as String? ?? 'Belum diuji',
      audioQuality: m['audioQuality'] as String? ?? 'Hi-Fi',
      autoMixEnabled: m['autoMixEnabled'] as bool? ?? true,
      prioritizeUsbDac: m['prioritizeUsbDac'] as bool? ?? true,
      smartShuffle: m['smartShuffle'] as bool? ?? true,
      keepPlayingWhenClosed: m['keepPlayingWhenClosed'] as bool? ?? true,
      hideExplicit: m['hideExplicit'] as bool? ?? false,
      savePlayHistory: m['savePlayHistory'] as bool? ?? true,
      apiBaseUrl: ((m['apiBaseUrl'] as String?)?.trim().isNotEmpty == true ? (m['apiBaseUrl'] as String).trim() : defaultApiBaseUrl),
    );
  }
}

class SonaraSettingsNotifier extends StateNotifier<SonaraSettings> {
  static const _storageKey = 'sonara_settings_v2';

  SonaraSettingsNotifier() : super(const SonaraSettings()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        state = SonaraSettings.fromJson(decoded);
      } catch (_) {}
    }
  }

  Future<void> update(SonaraSettings next) async {
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(next.toJson()));
  }

  Future<void> toggleDarkLight(Brightness currentBrightness) async {
    final nextMode = currentBrightness == Brightness.dark
        ? SonaraBrightnessMode.light
        : SonaraBrightnessMode.dark;
    await update(state.copyWith(brightnessMode: nextMode));
  }

  Future<void> applyLiteMode() async {
    await update(state.copyWith(
      glassBlur: false,
      glassLens: false,
      lyricsLineBlur: false,
      animatedCover: false,
      smoothAnimations: false,
      highRefreshRate: false,
      highImageQuality: false,
      preloadScreens: false,
      exportVideoQuality: '720p',
      lastBenchmarkResult: 'Mode Hemat (HP RAM 2-4 GB, 60 fps)',
    ));
  }

  Future<void> applyMaxPerformance() async {
    await update(state.copyWith(
      glassBlur: true,
      glassLens: true,
      lyricsLineBlur: true,
      animatedCover: true,
      smoothAnimations: true,
      highRefreshRate: true,
      highImageQuality: true,
      preloadScreens: true,
      exportVideoQuality: '1080p',
      lastBenchmarkResult: 'Cocok Maksimal, 120 fps',
    ));
  }

  Future<void> runDeviceBenchmark() async {
    final sw = Stopwatch()..start();
    int acc = 0;
    for (int i = 0; i < 400000; i++) {
      acc += (i * 31) ^ (i >> 2);
    }
    sw.stop();
    if (acc == -1) return;
    if (sw.elapsedMilliseconds <= 45) {
      await applyMaxPerformance();
    } else {
      await applyLiteMode();
    }
  }

  Future<void> resetDefaults() async {
    await update(const SonaraSettings());
  }
}

final sonaraSettingsProvider =
    StateNotifierProvider<SonaraSettingsNotifier, SonaraSettings>(
  (ref) => SonaraSettingsNotifier(),
);

ThemeData buildSonaraTheme(
  SonaraSettings settings,
  Brightness systemBrightness,
) {
  final p = SonaraPalette.resolve(
    preset: settings.colorPreset,
    mode: settings.brightnessMode,
    systemBrightness: systemBrightness,
  );

  final ColorScheme scheme = ColorScheme(
    brightness: p.brightness,
    primary: p.accent,
    onPrimary: Colors.white,
    secondary: p.textPrimary,
    onSecondary: p.canvas,
    error: const Color(0xFFD93025),
    onError: Colors.white,
    surface: p.surface,
    onSurface: p.textPrimary,
  );

  final FontWeight bodyWeight = [
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
  ][settings.fontWeightIndex.clamp(0, 3)];

  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.canvas,
    dividerColor: p.border,
    appBarTheme: AppBarTheme(
      backgroundColor: p.canvas,
      foregroundColor: p.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    textTheme: TextTheme(
      headlineSmall: TextStyle(
        color: p.textPrimary,
        fontWeight: FontWeight.w800,
      ),
      titleMedium: TextStyle(
        color: p.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      bodyMedium: TextStyle(
        color: p.textPrimary,
        fontWeight: bodyWeight,
      ),
      bodySmall: TextStyle(
        color: p.textSecondary,
        fontWeight: FontWeight.w600,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.border),
      ),
    ),
  );
}
