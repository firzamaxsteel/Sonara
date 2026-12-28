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

  // Tema & Tampilan
  final SonaraBrightnessMode brightnessMode;
  final SonaraColorPreset colorPreset;
  final SonaraCoverGlow coverGlow;
  final bool dynamicCoverInMusic;
  final double fontScale;
  final int fontWeightIndex; // 0: Tipis, 1: Biasa, 2: Sedang, 3: Tebal
  final String glassStyleMode; // 'kaca' | 'padat'
  final String themeColorMode; // 'bawaan' | 'kustom' | 'sistem' | 'dinamis'
  final String fontFamilyName;
  final bool boldText;
  final String appIconStyle; // 'halus' | 'garis' | 'tebal'
  final String launcherIconStyle; // Utama, Largo, Andante, Moderato, ...
  final bool launcherIconFollowWallpaper;
  final String settingsIconColorMode; // 'satu_warna' | 'berwarna'

  // Tampilan Pemutar (3 Macam Pemutar Card Song: Tegak, Klasik, Kartu Kaca)
  final String playerLayout; // 'tegak' | 'klasik' | 'kartu_kaca'
  final String playerCardBg; // 'sampul' | 'foto_sendiri'
  final bool player3dMotion;
  final String playerCoverStyle; // 'penuh' | 'kotak' | 'piringan'
  final String playerBarStyle; // 'batang' | 'gelombang' | 'garis'
  final String playerBgStyle; // 'kabut_sampul' | 'warna_polos'
  final bool swipeCoverToChange;
  final bool spotifyCoverClips;
  final bool keepScreenOnInPlayer;
  final String screenMotionMode; // 'statis' | 'ambient' | 'layar_malam'
  final bool showVolumeSliderInPlayer;
  final String miniPlayerMaterial; // 'kaca' | 'polos' | 'warna_lagu' | 'sampul' | 'malam'

  // Tampilan & Navigasi
  final bool collapseBarOnScroll;
  final bool glassMiniPlayer;
  final bool showReffMarker;
  final bool iosStyleMotion;
  final bool deskAmbientClock;
  final int startupTabIndex; // 0: Beranda, 1: Peta, 2: Belajar, 3: Profil
  final String navTabLabelMode; // 'semua' | 'aktif' | 'tanpa'
  final bool resumeLastTab;
  final bool swipeSongInList;
  final bool squareVideoThumb;
  final String gridSize; // 'kecil' | 'sedang' | 'besar'
  final bool streakAnimation;

  // Lirik
  final String lyricsStyle; // 'baris' | 'chat'
  final String lyricsAlign; // 'kiri' | 'tengah' | 'kanan'
  final String lyricsDensity; // 'rapat' | 'sedang' | 'lega'
  final bool dualSideDuet;
  final bool lyricsFollowPlayback;
  final bool dimOtherLines;
  final bool lyricsPauseDots;
  final bool lyricsTapToSeek;
  final bool lyricsFullscreenNoStatus;
  final bool lyricsOnCover;
  final bool lyricsOnLockScreen;
  final String lyricsRomanizationMode; // 'mati' | 'di_bawah' | 'ganti'
  final String lyricsTranslationMode; // 'gratis' | 'api'
  final String lyricsTranslationLang; // Indonesia, Inggris, dll.

  // Dynamic Island & Widget
  final bool dynamicIslandEnabled;
  final String dynamicIslandPreset; // Malam, Siang, Embun, Kristal, Senja
  final String diSurfaceStyle; // hitam, putih, otomatis, buram, bening, sampul, gradasi
  final bool diRimLight;
  final String diEqColorMode; // 'aksen' | 'teks'
  final String diBorderMode; // 'oto' | 'tanpa' | '1' | '2' | '4'
  final double diGlowPercent;
  final String diGlowColorMode; // 'aksen' | 'putih' | 'aplikasi'
  final double diOpacityPercent;
  final bool diShowCover;
  final String diCapsuleTextMode; // 'tanpa' | 'judul' | 'lirik'
  final bool diShowEq;
  final String diEqShape; // 'batang' | 'gelombang' | 'titik'
  final double diCapsuleWidthDp;
  final double diCapsuleHeightDp;
  final bool diDockTop;
  final bool diCoverSpin;
  final String diCoverShape; // 'kotak' | 'bulat' | 'piringan'
  final bool diSwipeTrack;
  final String diCardStyle; // Kartu, Mengambang, Minimal
  final String diCardLayout; // 'kartu' | 'baris'
  final double diCardWidthDp;
  final String diCardRadiusMode; // 'ikut_kapsul' | 'kecil' | 'sedang' | 'besar'
  final bool diCardShowArtist;
  final bool diCardShowLyrics;
  final bool diCardShowTime;
  final bool diCardShowPlayBtn;
  final bool diCardShowLikeBtn;
  final bool diCardShowVolume;
  final String diCardIconStyle; // 'isi' | 'garis'
  final double diOffsetY;
  final double diRadiusDp;
  final String diTapAction; // 'buka_kartu' | 'putar_jeda' | 'buka_app'
  final int diAutoCloseSeconds;
  final bool diHapticOnTouch;
  final bool diShowInLandscape;
  final bool diShowInFullscreen;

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
  final String performanceMode; // 'maksimal' | 'seimbang' | 'hemat' | 'kustom'
  final String lastBenchmarkResult;

  // Pemutaran & Equalizer
  final String audioQuality; // Hemat, Seimbang, Jernih, Hi-Fi, Kustom
  final String betweenTracksMode; // 'langsung' | 'crossfade_3' | 'crossfade_6' | 'automix'
  final String queuedSongBehavior; // 'pindahkan' | 'tambah_lagi'
  final bool autoMixEnabled;
  final bool prioritizeUsbDac;
  final bool smartShuffle;
  final String loudnessMode; // 'asli' | 'seragam'
  final String audioPrecision; // '16-bit' | '24-bit' | '32-bit'
  final bool eqEnabled;
  final String eqMode; // 'basic' | 'pro'
  final String eqPreset; // Asli, Bass tebal, Jernih, Lirih, Konser, Keliling, Lo-fi, Pelan + gema, Cepat, Melesat
  final bool eqAutoPreamp;
  final double eqPreampDb;
  final String onAppOpenAction; // 'lanjutkan' | 'diam'
  final String onBluetoothAction; // 'tunggu' | 'putar'
  final String morningMusicTime; // 'Belum ada' | '06:00' | ...
  final String onQueueEndAction; // 'sejenis' | 'berhenti'
  final String onOtherAudioAction; // 'jeda' | 'kecilkan' | 'tetap'
  final bool keepPlayingWhenClosed;
  final int sleepTimerMinutes; // 0 = Mati

  // Umum, Data & Akun
  final String appLanguage; // 'Indonesia' | 'English'
  final bool musicFollowCountry;
  final bool hideExplicit;
  final bool showVideoInList;
  final bool releaseRadarEnabled;
  final bool releaseNotifyEnabled;
  final String playlistAddPosition; // 'atas' | 'bawah'
  final bool openYtMusicLinks;
  final String downloadQuality; // 'Sedang' | 'Tinggi' | 'Hi-Fi'
  final bool autoDownloadLiked;
  final bool cachePlayedSongs;
  final double songCacheLimitGb;
  final int imageCacheLimitMb;
  final bool savePlayHistory;
  final bool saveSearchHistory;
  final bool ytMusicConnected;
  final bool spotifyConnected;
  final String lastBackupAt;
  final String apiBaseUrl;

  const SonaraSettings({
    this.brightnessMode = SonaraBrightnessMode.auto,
    this.colorPreset = SonaraColorPreset.warmPaper,
    this.coverGlow = SonaraCoverGlow.subtle,
    this.dynamicCoverInMusic = true,
    this.fontScale = 1.0,
    this.fontWeightIndex = 2,
    this.glassStyleMode = 'kaca',
    this.themeColorMode = 'bawaan',
    this.fontFamilyName = 'Bawaan',
    this.boldText = false,
    this.appIconStyle = 'halus',
    this.launcherIconStyle = 'Utama',
    this.launcherIconFollowWallpaper = true,
    this.settingsIconColorMode = 'satu_warna',
    this.playerLayout = 'tegak',
    this.playerCardBg = 'sampul',
    this.player3dMotion = true,
    this.playerCoverStyle = 'penuh',
    this.playerBarStyle = 'garis',
    this.playerBgStyle = 'kabut_sampul',
    this.swipeCoverToChange = true,
    this.spotifyCoverClips = false,
    this.keepScreenOnInPlayer = false,
    this.screenMotionMode = 'ambient',
    this.showVolumeSliderInPlayer = true,
    this.miniPlayerMaterial = 'warna_lagu',
    this.collapseBarOnScroll = true,
    this.glassMiniPlayer = true,
    this.showReffMarker = true,
    this.iosStyleMotion = true,
    this.deskAmbientClock = false,
    this.startupTabIndex = 0,
    this.navTabLabelMode = 'semua',
    this.resumeLastTab = false,
    this.swipeSongInList = true,
    this.squareVideoThumb = true,
    this.gridSize = 'kecil',
    this.streakAnimation = true,
    this.lyricsStyle = 'baris',
    this.lyricsAlign = 'kiri',
    this.lyricsDensity = 'sedang',
    this.dualSideDuet = true,
    this.lyricsFollowPlayback = true,
    this.dimOtherLines = true,
    this.lyricsPauseDots = true,
    this.lyricsTapToSeek = true,
    this.lyricsFullscreenNoStatus = false,
    this.lyricsOnCover = true,
    this.lyricsOnLockScreen = false,
    this.lyricsRomanizationMode = 'di_bawah',
    this.lyricsTranslationMode = 'gratis',
    this.lyricsTranslationLang = 'Indonesia',
    this.dynamicIslandEnabled = true,
    this.dynamicIslandPreset = 'Malam',
    this.diSurfaceStyle = 'hitam',
    this.diRimLight = true,
    this.diEqColorMode = 'aksen',
    this.diBorderMode = 'oto',
    this.diGlowPercent = 100.0,
    this.diGlowColorMode = 'aksen',
    this.diOpacityPercent = 0.0,
    this.diShowCover = true,
    this.diCapsuleTextMode = 'lirik',
    this.diShowEq = true,
    this.diEqShape = 'gelombang',
    this.diCapsuleWidthDp = 264.0,
    this.diCapsuleHeightDp = 36.0,
    this.diDockTop = false,
    this.diCoverSpin = true,
    this.diCoverShape = 'kotak',
    this.diSwipeTrack = true,
    this.diCardStyle = 'Kartu',
    this.diCardLayout = 'kartu',
    this.diCardWidthDp = 344.0,
    this.diCardRadiusMode = 'besar',
    this.diCardShowArtist = true,
    this.diCardShowLyrics = true,
    this.diCardShowTime = true,
    this.diCardShowPlayBtn = true,
    this.diCardShowLikeBtn = true,
    this.diCardShowVolume = false,
    this.diCardIconStyle = 'isi',
    this.diOffsetY = 0.0,
    this.diRadiusDp = 24.0,
    this.diTapAction = 'buka_kartu',
    this.diAutoCloseSeconds = 5,
    this.diHapticOnTouch = true,
    this.diShowInLandscape = true,
    this.diShowInFullscreen = false,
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
    this.performanceMode = 'kustom',
    this.lastBenchmarkResult = 'Belum dites',
    this.audioQuality = 'Jernih',
    this.betweenTracksMode = 'langsung',
    this.queuedSongBehavior = 'pindahkan',
    this.autoMixEnabled = true,
    this.prioritizeUsbDac = true,
    this.smartShuffle = true,
    this.loudnessMode = 'asli',
    this.audioPrecision = '16-bit',
    this.eqEnabled = true,
    this.eqMode = 'basic',
    this.eqPreset = 'Jernih',
    this.eqAutoPreamp = true,
    this.eqPreampDb = 0.0,
    this.onAppOpenAction = 'lanjutkan',
    this.onBluetoothAction = 'tunggu',
    this.morningMusicTime = 'Belum ada',
    this.onQueueEndAction = 'sejenis',
    this.onOtherAudioAction = 'jeda',
    this.keepPlayingWhenClosed = true,
    this.sleepTimerMinutes = 0,
    this.appLanguage = 'Indonesia',
    this.musicFollowCountry = true,
    this.hideExplicit = false,
    this.showVideoInList = false,
    this.releaseRadarEnabled = true,
    this.releaseNotifyEnabled = true,
    this.playlistAddPosition = 'atas',
    this.openYtMusicLinks = true,
    this.downloadQuality = 'Tinggi',
    this.autoDownloadLiked = false,
    this.cachePlayedSongs = true,
    this.songCacheLimitGb = 2.0,
    this.imageCacheLimitMb = 500,
    this.savePlayHistory = true,
    this.saveSearchHistory = true,
    this.ytMusicConnected = false,
    this.spotifyConnected = false,
    this.lastBackupAt = 'Belum pernah',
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

  String get playerLayoutLabel {
    switch (playerLayout) {
      case 'tegak':
        return 'Tegak';
      case 'klasik':
        return 'Klasik';
      default:
        return 'Kartu Kaca';
    }
  }

  SonaraSettings copyWith({
    SonaraBrightnessMode? brightnessMode,
    SonaraColorPreset? colorPreset,
    SonaraCoverGlow? coverGlow,
    bool? dynamicCoverInMusic,
    double? fontScale,
    int? fontWeightIndex,
    String? glassStyleMode,
    String? themeColorMode,
    String? fontFamilyName,
    bool? boldText,
    String? appIconStyle,
    String? launcherIconStyle,
    bool? launcherIconFollowWallpaper,
    String? settingsIconColorMode,
    String? playerLayout,
    String? playerCardBg,
    bool? player3dMotion,
    String? playerCoverStyle,
    String? playerBarStyle,
    String? playerBgStyle,
    bool? swipeCoverToChange,
    bool? spotifyCoverClips,
    bool? keepScreenOnInPlayer,
    String? screenMotionMode,
    bool? showVolumeSliderInPlayer,
    String? miniPlayerMaterial,
    bool? collapseBarOnScroll,
    bool? glassMiniPlayer,
    bool? showReffMarker,
    bool? iosStyleMotion,
    bool? deskAmbientClock,
    int? startupTabIndex,
    String? navTabLabelMode,
    bool? resumeLastTab,
    bool? swipeSongInList,
    bool? squareVideoThumb,
    String? gridSize,
    bool? streakAnimation,
    String? lyricsStyle,
    String? lyricsAlign,
    String? lyricsDensity,
    bool? dualSideDuet,
    bool? lyricsFollowPlayback,
    bool? dimOtherLines,
    bool? lyricsPauseDots,
    bool? lyricsTapToSeek,
    bool? lyricsFullscreenNoStatus,
    bool? lyricsOnCover,
    bool? lyricsOnLockScreen,
    String? lyricsRomanizationMode,
    String? lyricsTranslationMode,
    String? lyricsTranslationLang,
    bool? dynamicIslandEnabled,
    String? dynamicIslandPreset,
    String? diSurfaceStyle,
    bool? diRimLight,
    String? diEqColorMode,
    String? diBorderMode,
    double? diGlowPercent,
    String? diGlowColorMode,
    double? diOpacityPercent,
    bool? diShowCover,
    String? diCapsuleTextMode,
    bool? diShowEq,
    String? diEqShape,
    double? diCapsuleWidthDp,
    double? diCapsuleHeightDp,
    bool? diDockTop,
    bool? diCoverSpin,
    String? diCoverShape,
    bool? diSwipeTrack,
    String? diCardStyle,
    String? diCardLayout,
    double? diCardWidthDp,
    String? diCardRadiusMode,
    bool? diCardShowArtist,
    bool? diCardShowLyrics,
    bool? diCardShowTime,
    bool? diCardShowPlayBtn,
    bool? diCardShowLikeBtn,
    bool? diCardShowVolume,
    String? diCardIconStyle,
    double? diOffsetY,
    double? diRadiusDp,
    String? diTapAction,
    int? diAutoCloseSeconds,
    bool? diHapticOnTouch,
    bool? diShowInLandscape,
    bool? diShowInFullscreen,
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
    String? performanceMode,
    String? lastBenchmarkResult,
    String? audioQuality,
    String? betweenTracksMode,
    String? queuedSongBehavior,
    bool? autoMixEnabled,
    bool? prioritizeUsbDac,
    bool? smartShuffle,
    String? loudnessMode,
    String? audioPrecision,
    bool? eqEnabled,
    String? eqMode,
    String? eqPreset,
    bool? eqAutoPreamp,
    double? eqPreampDb,
    String? onAppOpenAction,
    String? onBluetoothAction,
    String? morningMusicTime,
    String? onQueueEndAction,
    String? onOtherAudioAction,
    bool? keepPlayingWhenClosed,
    int? sleepTimerMinutes,
    String? appLanguage,
    bool? musicFollowCountry,
    bool? hideExplicit,
    bool? showVideoInList,
    bool? releaseRadarEnabled,
    bool? releaseNotifyEnabled,
    String? playlistAddPosition,
    bool? openYtMusicLinks,
    String? downloadQuality,
    bool? autoDownloadLiked,
    bool? cachePlayedSongs,
    double? songCacheLimitGb,
    int? imageCacheLimitMb,
    bool? savePlayHistory,
    bool? saveSearchHistory,
    bool? ytMusicConnected,
    bool? spotifyConnected,
    String? lastBackupAt,
    String? apiBaseUrl,
  }) {
    return SonaraSettings(
      brightnessMode: brightnessMode ?? this.brightnessMode,
      colorPreset: colorPreset ?? this.colorPreset,
      coverGlow: coverGlow ?? this.coverGlow,
      dynamicCoverInMusic: dynamicCoverInMusic ?? this.dynamicCoverInMusic,
      fontScale: fontScale ?? this.fontScale,
      fontWeightIndex: fontWeightIndex ?? this.fontWeightIndex,
      glassStyleMode: glassStyleMode ?? this.glassStyleMode,
      themeColorMode: themeColorMode ?? this.themeColorMode,
      fontFamilyName: fontFamilyName ?? this.fontFamilyName,
      boldText: boldText ?? this.boldText,
      appIconStyle: appIconStyle ?? this.appIconStyle,
      launcherIconStyle: launcherIconStyle ?? this.launcherIconStyle,
      launcherIconFollowWallpaper:
          launcherIconFollowWallpaper ?? this.launcherIconFollowWallpaper,
      settingsIconColorMode:
          settingsIconColorMode ?? this.settingsIconColorMode,
      playerLayout: playerLayout ?? this.playerLayout,
      playerCardBg: playerCardBg ?? this.playerCardBg,
      player3dMotion: player3dMotion ?? this.player3dMotion,
      playerCoverStyle: playerCoverStyle ?? this.playerCoverStyle,
      playerBarStyle: playerBarStyle ?? this.playerBarStyle,
      playerBgStyle: playerBgStyle ?? this.playerBgStyle,
      swipeCoverToChange: swipeCoverToChange ?? this.swipeCoverToChange,
      spotifyCoverClips: spotifyCoverClips ?? this.spotifyCoverClips,
      keepScreenOnInPlayer: keepScreenOnInPlayer ?? this.keepScreenOnInPlayer,
      screenMotionMode: screenMotionMode ?? this.screenMotionMode,
      showVolumeSliderInPlayer:
          showVolumeSliderInPlayer ?? this.showVolumeSliderInPlayer,
      miniPlayerMaterial: miniPlayerMaterial ?? this.miniPlayerMaterial,
      collapseBarOnScroll: collapseBarOnScroll ?? this.collapseBarOnScroll,
      glassMiniPlayer: glassMiniPlayer ?? this.glassMiniPlayer,
      showReffMarker: showReffMarker ?? this.showReffMarker,
      iosStyleMotion: iosStyleMotion ?? this.iosStyleMotion,
      deskAmbientClock: deskAmbientClock ?? this.deskAmbientClock,
      startupTabIndex: startupTabIndex ?? this.startupTabIndex,
      navTabLabelMode: navTabLabelMode ?? this.navTabLabelMode,
      resumeLastTab: resumeLastTab ?? this.resumeLastTab,
      swipeSongInList: swipeSongInList ?? this.swipeSongInList,
      squareVideoThumb: squareVideoThumb ?? this.squareVideoThumb,
      gridSize: gridSize ?? this.gridSize,
      streakAnimation: streakAnimation ?? this.streakAnimation,
      lyricsStyle: lyricsStyle ?? this.lyricsStyle,
      lyricsAlign: lyricsAlign ?? this.lyricsAlign,
      lyricsDensity: lyricsDensity ?? this.lyricsDensity,
      dualSideDuet: dualSideDuet ?? this.dualSideDuet,
      lyricsFollowPlayback: lyricsFollowPlayback ?? this.lyricsFollowPlayback,
      dimOtherLines: dimOtherLines ?? this.dimOtherLines,
      lyricsPauseDots: lyricsPauseDots ?? this.lyricsPauseDots,
      lyricsTapToSeek: lyricsTapToSeek ?? this.lyricsTapToSeek,
      lyricsFullscreenNoStatus:
          lyricsFullscreenNoStatus ?? this.lyricsFullscreenNoStatus,
      lyricsOnCover: lyricsOnCover ?? this.lyricsOnCover,
      lyricsOnLockScreen: lyricsOnLockScreen ?? this.lyricsOnLockScreen,
      lyricsRomanizationMode:
          lyricsRomanizationMode ?? this.lyricsRomanizationMode,
      lyricsTranslationMode:
          lyricsTranslationMode ?? this.lyricsTranslationMode,
      lyricsTranslationLang:
          lyricsTranslationLang ?? this.lyricsTranslationLang,
      dynamicIslandEnabled: dynamicIslandEnabled ?? this.dynamicIslandEnabled,
      dynamicIslandPreset: dynamicIslandPreset ?? this.dynamicIslandPreset,
      diSurfaceStyle: diSurfaceStyle ?? this.diSurfaceStyle,
      diRimLight: diRimLight ?? this.diRimLight,
      diEqColorMode: diEqColorMode ?? this.diEqColorMode,
      diBorderMode: diBorderMode ?? this.diBorderMode,
      diGlowPercent: diGlowPercent ?? this.diGlowPercent,
      diGlowColorMode: diGlowColorMode ?? this.diGlowColorMode,
      diOpacityPercent: diOpacityPercent ?? this.diOpacityPercent,
      diShowCover: diShowCover ?? this.diShowCover,
      diCapsuleTextMode: diCapsuleTextMode ?? this.diCapsuleTextMode,
      diShowEq: diShowEq ?? this.diShowEq,
      diEqShape: diEqShape ?? this.diEqShape,
      diCapsuleWidthDp: diCapsuleWidthDp ?? this.diCapsuleWidthDp,
      diCapsuleHeightDp: diCapsuleHeightDp ?? this.diCapsuleHeightDp,
      diDockTop: diDockTop ?? this.diDockTop,
      diCoverSpin: diCoverSpin ?? this.diCoverSpin,
      diCoverShape: diCoverShape ?? this.diCoverShape,
      diSwipeTrack: diSwipeTrack ?? this.diSwipeTrack,
      diCardStyle: diCardStyle ?? this.diCardStyle,
      diCardLayout: diCardLayout ?? this.diCardLayout,
      diCardWidthDp: diCardWidthDp ?? this.diCardWidthDp,
      diCardRadiusMode: diCardRadiusMode ?? this.diCardRadiusMode,
      diCardShowArtist: diCardShowArtist ?? this.diCardShowArtist,
      diCardShowLyrics: diCardShowLyrics ?? this.diCardShowLyrics,
      diCardShowTime: diCardShowTime ?? this.diCardShowTime,
      diCardShowPlayBtn: diCardShowPlayBtn ?? this.diCardShowPlayBtn,
      diCardShowLikeBtn: diCardShowLikeBtn ?? this.diCardShowLikeBtn,
      diCardShowVolume: diCardShowVolume ?? this.diCardShowVolume,
      diCardIconStyle: diCardIconStyle ?? this.diCardIconStyle,
      diOffsetY: diOffsetY ?? this.diOffsetY,
      diRadiusDp: diRadiusDp ?? this.diRadiusDp,
      diTapAction: diTapAction ?? this.diTapAction,
      diAutoCloseSeconds: diAutoCloseSeconds ?? this.diAutoCloseSeconds,
      diHapticOnTouch: diHapticOnTouch ?? this.diHapticOnTouch,
      diShowInLandscape: diShowInLandscape ?? this.diShowInLandscape,
      diShowInFullscreen: diShowInFullscreen ?? this.diShowInFullscreen,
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
      performanceMode: performanceMode ?? this.performanceMode,
      lastBenchmarkResult: lastBenchmarkResult ?? this.lastBenchmarkResult,
      audioQuality: audioQuality ?? this.audioQuality,
      betweenTracksMode: betweenTracksMode ?? this.betweenTracksMode,
      queuedSongBehavior: queuedSongBehavior ?? this.queuedSongBehavior,
      autoMixEnabled: autoMixEnabled ?? this.autoMixEnabled,
      prioritizeUsbDac: prioritizeUsbDac ?? this.prioritizeUsbDac,
      smartShuffle: smartShuffle ?? this.smartShuffle,
      loudnessMode: loudnessMode ?? this.loudnessMode,
      audioPrecision: audioPrecision ?? this.audioPrecision,
      eqEnabled: eqEnabled ?? this.eqEnabled,
      eqMode: eqMode ?? this.eqMode,
      eqPreset: eqPreset ?? this.eqPreset,
      eqAutoPreamp: eqAutoPreamp ?? this.eqAutoPreamp,
      eqPreampDb: eqPreampDb ?? this.eqPreampDb,
      onAppOpenAction: onAppOpenAction ?? this.onAppOpenAction,
      onBluetoothAction: onBluetoothAction ?? this.onBluetoothAction,
      morningMusicTime: morningMusicTime ?? this.morningMusicTime,
      onQueueEndAction: onQueueEndAction ?? this.onQueueEndAction,
      onOtherAudioAction: onOtherAudioAction ?? this.onOtherAudioAction,
      keepPlayingWhenClosed:
          keepPlayingWhenClosed ?? this.keepPlayingWhenClosed,
      sleepTimerMinutes: sleepTimerMinutes ?? this.sleepTimerMinutes,
      appLanguage: appLanguage ?? this.appLanguage,
      musicFollowCountry: musicFollowCountry ?? this.musicFollowCountry,
      hideExplicit: hideExplicit ?? this.hideExplicit,
      showVideoInList: showVideoInList ?? this.showVideoInList,
      releaseRadarEnabled: releaseRadarEnabled ?? this.releaseRadarEnabled,
      releaseNotifyEnabled: releaseNotifyEnabled ?? this.releaseNotifyEnabled,
      playlistAddPosition: playlistAddPosition ?? this.playlistAddPosition,
      openYtMusicLinks: openYtMusicLinks ?? this.openYtMusicLinks,
      downloadQuality: downloadQuality ?? this.downloadQuality,
      autoDownloadLiked: autoDownloadLiked ?? this.autoDownloadLiked,
      cachePlayedSongs: cachePlayedSongs ?? this.cachePlayedSongs,
      songCacheLimitGb: songCacheLimitGb ?? this.songCacheLimitGb,
      imageCacheLimitMb: imageCacheLimitMb ?? this.imageCacheLimitMb,
      savePlayHistory: savePlayHistory ?? this.savePlayHistory,
      saveSearchHistory: saveSearchHistory ?? this.saveSearchHistory,
      ytMusicConnected: ytMusicConnected ?? this.ytMusicConnected,
      spotifyConnected: spotifyConnected ?? this.spotifyConnected,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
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
        'glassStyleMode': glassStyleMode,
        'themeColorMode': themeColorMode,
        'fontFamilyName': fontFamilyName,
        'boldText': boldText,
        'appIconStyle': appIconStyle,
        'launcherIconStyle': launcherIconStyle,
        'launcherIconFollowWallpaper': launcherIconFollowWallpaper,
        'settingsIconColorMode': settingsIconColorMode,
        'playerLayout': playerLayout,
        'playerCardBg': playerCardBg,
        'player3dMotion': player3dMotion,
        'playerCoverStyle': playerCoverStyle,
        'playerBarStyle': playerBarStyle,
        'playerBgStyle': playerBgStyle,
        'swipeCoverToChange': swipeCoverToChange,
        'spotifyCoverClips': spotifyCoverClips,
        'keepScreenOnInPlayer': keepScreenOnInPlayer,
        'screenMotionMode': screenMotionMode,
        'showVolumeSliderInPlayer': showVolumeSliderInPlayer,
        'miniPlayerMaterial': miniPlayerMaterial,
        'collapseBarOnScroll': collapseBarOnScroll,
        'glassMiniPlayer': glassMiniPlayer,
        'showReffMarker': showReffMarker,
        'iosStyleMotion': iosStyleMotion,
        'deskAmbientClock': deskAmbientClock,
        'startupTabIndex': startupTabIndex,
        'navTabLabelMode': navTabLabelMode,
        'resumeLastTab': resumeLastTab,
        'swipeSongInList': swipeSongInList,
        'squareVideoThumb': squareVideoThumb,
        'gridSize': gridSize,
        'streakAnimation': streakAnimation,
        'lyricsStyle': lyricsStyle,
        'lyricsAlign': lyricsAlign,
        'lyricsDensity': lyricsDensity,
        'dualSideDuet': dualSideDuet,
        'lyricsFollowPlayback': lyricsFollowPlayback,
        'dimOtherLines': dimOtherLines,
        'lyricsPauseDots': lyricsPauseDots,
        'lyricsTapToSeek': lyricsTapToSeek,
        'lyricsFullscreenNoStatus': lyricsFullscreenNoStatus,
        'lyricsOnCover': lyricsOnCover,
        'lyricsOnLockScreen': lyricsOnLockScreen,
        'lyricsRomanizationMode': lyricsRomanizationMode,
        'lyricsTranslationMode': lyricsTranslationMode,
        'lyricsTranslationLang': lyricsTranslationLang,
        'dynamicIslandEnabled': dynamicIslandEnabled,
        'dynamicIslandPreset': dynamicIslandPreset,
        'diSurfaceStyle': diSurfaceStyle,
        'diRimLight': diRimLight,
        'diEqColorMode': diEqColorMode,
        'diBorderMode': diBorderMode,
        'diGlowPercent': diGlowPercent,
        'diGlowColorMode': diGlowColorMode,
        'diOpacityPercent': diOpacityPercent,
        'diShowCover': diShowCover,
        'diCapsuleTextMode': diCapsuleTextMode,
        'diShowEq': diShowEq,
        'diEqShape': diEqShape,
        'diCapsuleWidthDp': diCapsuleWidthDp,
        'diCapsuleHeightDp': diCapsuleHeightDp,
        'diDockTop': diDockTop,
        'diCoverSpin': diCoverSpin,
        'diCoverShape': diCoverShape,
        'diSwipeTrack': diSwipeTrack,
        'diCardStyle': diCardStyle,
        'diCardLayout': diCardLayout,
        'diCardWidthDp': diCardWidthDp,
        'diCardRadiusMode': diCardRadiusMode,
        'diCardShowArtist': diCardShowArtist,
        'diCardShowLyrics': diCardShowLyrics,
        'diCardShowTime': diCardShowTime,
        'diCardShowPlayBtn': diCardShowPlayBtn,
        'diCardShowLikeBtn': diCardShowLikeBtn,
        'diCardShowVolume': diCardShowVolume,
        'diCardIconStyle': diCardIconStyle,
        'diOffsetY': diOffsetY,
        'diRadiusDp': diRadiusDp,
        'diTapAction': diTapAction,
        'diAutoCloseSeconds': diAutoCloseSeconds,
        'diHapticOnTouch': diHapticOnTouch,
        'diShowInLandscape': diShowInLandscape,
        'diShowInFullscreen': diShowInFullscreen,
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
        'performanceMode': performanceMode,
        'lastBenchmarkResult': lastBenchmarkResult,
        'audioQuality': audioQuality,
        'betweenTracksMode': betweenTracksMode,
        'queuedSongBehavior': queuedSongBehavior,
        'autoMixEnabled': autoMixEnabled,
        'prioritizeUsbDac': prioritizeUsbDac,
        'smartShuffle': smartShuffle,
        'loudnessMode': loudnessMode,
        'audioPrecision': audioPrecision,
        'eqEnabled': eqEnabled,
        'eqMode': eqMode,
        'eqPreset': eqPreset,
        'eqAutoPreamp': eqAutoPreamp,
        'eqPreampDb': eqPreampDb,
        'onAppOpenAction': onAppOpenAction,
        'onBluetoothAction': onBluetoothAction,
        'morningMusicTime': morningMusicTime,
        'onQueueEndAction': onQueueEndAction,
        'onOtherAudioAction': onOtherAudioAction,
        'keepPlayingWhenClosed': keepPlayingWhenClosed,
        'sleepTimerMinutes': sleepTimerMinutes,
        'appLanguage': appLanguage,
        'musicFollowCountry': musicFollowCountry,
        'hideExplicit': hideExplicit,
        'showVideoInList': showVideoInList,
        'releaseRadarEnabled': releaseRadarEnabled,
        'releaseNotifyEnabled': releaseNotifyEnabled,
        'playlistAddPosition': playlistAddPosition,
        'openYtMusicLinks': openYtMusicLinks,
        'downloadQuality': downloadQuality,
        'autoDownloadLiked': autoDownloadLiked,
        'cachePlayedSongs': cachePlayedSongs,
        'songCacheLimitGb': songCacheLimitGb,
        'imageCacheLimitMb': imageCacheLimitMb,
        'savePlayHistory': savePlayHistory,
        'saveSearchHistory': saveSearchHistory,
        'ytMusicConnected': ytMusicConnected,
        'spotifyConnected': spotifyConnected,
        'lastBackupAt': lastBackupAt,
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
      glassStyleMode: m['glassStyleMode'] as String? ?? 'kaca',
      themeColorMode: m['themeColorMode'] as String? ?? 'bawaan',
      fontFamilyName: m['fontFamilyName'] as String? ?? 'Bawaan',
      boldText: m['boldText'] as bool? ?? false,
      appIconStyle: m['appIconStyle'] as String? ?? 'halus',
      launcherIconStyle: m['launcherIconStyle'] as String? ?? 'Utama',
      launcherIconFollowWallpaper:
          m['launcherIconFollowWallpaper'] as bool? ?? true,
      settingsIconColorMode:
          m['settingsIconColorMode'] as String? ?? 'satu_warna',
      playerLayout: m['playerLayout'] as String? ?? 'tegak',
      playerCardBg: m['playerCardBg'] as String? ?? 'sampul',
      player3dMotion: m['player3dMotion'] as bool? ?? true,
      playerCoverStyle: m['playerCoverStyle'] as String? ?? 'penuh',
      playerBarStyle: m['playerBarStyle'] as String? ?? 'garis',
      playerBgStyle: m['playerBgStyle'] as String? ?? 'kabut_sampul',
      swipeCoverToChange: m['swipeCoverToChange'] as bool? ?? true,
      spotifyCoverClips: m['spotifyCoverClips'] as bool? ?? false,
      keepScreenOnInPlayer: m['keepScreenOnInPlayer'] as bool? ?? false,
      screenMotionMode: m['screenMotionMode'] as String? ?? 'ambient',
      showVolumeSliderInPlayer: m['showVolumeSliderInPlayer'] as bool? ?? true,
      miniPlayerMaterial: m['miniPlayerMaterial'] as String? ?? 'warna_lagu',
      collapseBarOnScroll: m['collapseBarOnScroll'] as bool? ?? true,
      glassMiniPlayer: m['glassMiniPlayer'] as bool? ?? true,
      showReffMarker: m['showReffMarker'] as bool? ?? true,
      iosStyleMotion: m['iosStyleMotion'] as bool? ?? true,
      deskAmbientClock: m['deskAmbientClock'] as bool? ?? false,
      startupTabIndex: m['startupTabIndex'] as int? ?? 0,
      navTabLabelMode: m['navTabLabelMode'] as String? ?? 'semua',
      resumeLastTab: m['resumeLastTab'] as bool? ?? false,
      swipeSongInList: m['swipeSongInList'] as bool? ?? true,
      squareVideoThumb: m['squareVideoThumb'] as bool? ?? true,
      gridSize: m['gridSize'] as String? ?? 'kecil',
      streakAnimation: m['streakAnimation'] as bool? ?? true,
      lyricsStyle: m['lyricsStyle'] as String? ?? 'baris',
      lyricsAlign: m['lyricsAlign'] as String? ?? 'kiri',
      lyricsDensity: m['lyricsDensity'] as String? ?? 'sedang',
      dualSideDuet: m['dualSideDuet'] as bool? ?? true,
      lyricsFollowPlayback: m['lyricsFollowPlayback'] as bool? ?? true,
      dimOtherLines: m['dimOtherLines'] as bool? ?? true,
      lyricsPauseDots: m['lyricsPauseDots'] as bool? ?? true,
      lyricsTapToSeek: m['lyricsTapToSeek'] as bool? ?? true,
      lyricsFullscreenNoStatus: m['lyricsFullscreenNoStatus'] as bool? ?? false,
      lyricsOnCover: m['lyricsOnCover'] as bool? ?? true,
      lyricsOnLockScreen: m['lyricsOnLockScreen'] as bool? ?? false,
      lyricsRomanizationMode: m['lyricsRomanizationMode'] as String? ?? 'di_bawah',
      lyricsTranslationMode: m['lyricsTranslationMode'] as String? ?? 'gratis',
      lyricsTranslationLang: m['lyricsTranslationLang'] as String? ?? 'Indonesia',
      dynamicIslandEnabled: m['dynamicIslandEnabled'] as bool? ?? true,
      dynamicIslandPreset: m['dynamicIslandPreset'] as String? ?? 'Malam',
      diSurfaceStyle: m['diSurfaceStyle'] as String? ?? 'hitam',
      diRimLight: m['diRimLight'] as bool? ?? true,
      diEqColorMode: m['diEqColorMode'] as String? ?? 'aksen',
      diBorderMode: m['diBorderMode'] as String? ?? 'oto',
      diGlowPercent: (m['diGlowPercent'] as num? ?? 100.0).toDouble(),
      diGlowColorMode: m['diGlowColorMode'] as String? ?? 'aksen',
      diOpacityPercent: (m['diOpacityPercent'] as num? ?? 0.0).toDouble(),
      diShowCover: m['diShowCover'] as bool? ?? true,
      diCapsuleTextMode: m['diCapsuleTextMode'] as String? ?? 'lirik',
      diShowEq: m['diShowEq'] as bool? ?? true,
      diEqShape: m['diEqShape'] as String? ?? 'gelombang',
      diCapsuleWidthDp: (m['diCapsuleWidthDp'] as num? ?? 264.0).toDouble(),
      diCapsuleHeightDp: (m['diCapsuleHeightDp'] as num? ?? 36.0).toDouble(),
      diDockTop: m['diDockTop'] as bool? ?? false,
      diCoverSpin: m['diCoverSpin'] as bool? ?? true,
      diCoverShape: m['diCoverShape'] as String? ?? 'kotak',
      diSwipeTrack: m['diSwipeTrack'] as bool? ?? true,
      diCardStyle: m['diCardStyle'] as String? ?? 'Kartu',
      diCardLayout: m['diCardLayout'] as String? ?? 'kartu',
      diCardWidthDp: (m['diCardWidthDp'] as num? ?? 344.0).toDouble(),
      diCardRadiusMode: m['diCardRadiusMode'] as String? ?? 'besar',
      diCardShowArtist: m['diCardShowArtist'] as bool? ?? true,
      diCardShowLyrics: m['diCardShowLyrics'] as bool? ?? true,
      diCardShowTime: m['diCardShowTime'] as bool? ?? true,
      diCardShowPlayBtn: m['diCardShowPlayBtn'] as bool? ?? true,
      diCardShowLikeBtn: m['diCardShowLikeBtn'] as bool? ?? true,
      diCardShowVolume: m['diCardShowVolume'] as bool? ?? false,
      diCardIconStyle: m['diCardIconStyle'] as String? ?? 'isi',
      diOffsetY: (m['diOffsetY'] as num? ?? 0.0).toDouble(),
      diRadiusDp: (m['diRadiusDp'] as num? ?? 24.0).toDouble(),
      diTapAction: m['diTapAction'] as String? ?? 'buka_kartu',
      diAutoCloseSeconds: m['diAutoCloseSeconds'] as int? ?? 5,
      diHapticOnTouch: m['diHapticOnTouch'] as bool? ?? true,
      diShowInLandscape: m['diShowInLandscape'] as bool? ?? true,
      diShowInFullscreen: m['diShowInFullscreen'] as bool? ?? false,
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
      performanceMode: m['performanceMode'] as String? ?? 'kustom',
      lastBenchmarkResult:
          m['lastBenchmarkResult'] as String? ?? 'Belum dites',
      audioQuality: m['audioQuality'] as String? ?? 'Jernih',
      betweenTracksMode: m['betweenTracksMode'] as String? ?? 'langsung',
      queuedSongBehavior: m['queuedSongBehavior'] as String? ?? 'pindahkan',
      autoMixEnabled: m['autoMixEnabled'] as bool? ?? true,
      prioritizeUsbDac: m['prioritizeUsbDac'] as bool? ?? true,
      smartShuffle: m['smartShuffle'] as bool? ?? true,
      loudnessMode: m['loudnessMode'] as String? ?? 'asli',
      audioPrecision: m['audioPrecision'] as String? ?? '16-bit',
      eqEnabled: m['eqEnabled'] as bool? ?? true,
      eqMode: m['eqMode'] as String? ?? 'basic',
      eqPreset: m['eqPreset'] as String? ?? 'Jernih',
      eqAutoPreamp: m['eqAutoPreamp'] as bool? ?? true,
      eqPreampDb: (m['eqPreampDb'] as num? ?? 0.0).toDouble(),
      onAppOpenAction: m['onAppOpenAction'] as String? ?? 'lanjutkan',
      onBluetoothAction: m['onBluetoothAction'] as String? ?? 'tunggu',
      morningMusicTime: m['morningMusicTime'] as String? ?? 'Belum ada',
      onQueueEndAction: m['onQueueEndAction'] as String? ?? 'sejenis',
      onOtherAudioAction: m['onOtherAudioAction'] as String? ?? 'jeda',
      keepPlayingWhenClosed: m['keepPlayingWhenClosed'] as bool? ?? true,
      sleepTimerMinutes: m['sleepTimerMinutes'] as int? ?? 0,
      appLanguage: m['appLanguage'] as String? ?? 'Indonesia',
      musicFollowCountry: m['musicFollowCountry'] as bool? ?? true,
      hideExplicit: m['hideExplicit'] as bool? ?? false,
      showVideoInList: m['showVideoInList'] as bool? ?? false,
      releaseRadarEnabled: m['releaseRadarEnabled'] as bool? ?? true,
      releaseNotifyEnabled: m['releaseNotifyEnabled'] as bool? ?? true,
      playlistAddPosition: m['playlistAddPosition'] as String? ?? 'atas',
      openYtMusicLinks: m['openYtMusicLinks'] as bool? ?? true,
      downloadQuality: m['downloadQuality'] as String? ?? 'Tinggi',
      autoDownloadLiked: m['autoDownloadLiked'] as bool? ?? false,
      cachePlayedSongs: m['cachePlayedSongs'] as bool? ?? true,
      songCacheLimitGb: (m['songCacheLimitGb'] as num? ?? 2.0).toDouble(),
      imageCacheLimitMb: m['imageCacheLimitMb'] as int? ?? 500,
      savePlayHistory: m['savePlayHistory'] as bool? ?? true,
      saveSearchHistory: m['saveSearchHistory'] as bool? ?? true,
      ytMusicConnected: m['ytMusicConnected'] as bool? ?? false,
      spotifyConnected: m['spotifyConnected'] as bool? ?? false,
      lastBackupAt: m['lastBackupAt'] as String? ?? 'Belum pernah',
      apiBaseUrl: ((m['apiBaseUrl'] as String?)?.trim().isNotEmpty == true
          ? (m['apiBaseUrl'] as String).trim()
          : defaultApiBaseUrl),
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

  Future<void> reload() => _load();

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
      glassStyleMode: 'padat',
      glassBlur: false,
      glassLens: false,
      lyricsLineBlur: false,
      animatedCover: false,
      smoothAnimations: false,
      highRefreshRate: false,
      highImageQuality: false,
      preloadScreens: false,
      exportVideoQuality: '720p',
      performanceMode: 'hemat',
      lastBenchmarkResult: 'Mode Hemat (HP RAM 2-4 GB, 60 fps)',
    ));
  }

  Future<void> applyBalancedPerformance() async {
    await update(state.copyWith(
      glassStyleMode: 'kaca',
      glassBlur: true,
      glassLens: false,
      lyricsLineBlur: true,
      animatedCover: false,
      smoothAnimations: true,
      highRefreshRate: true,
      highImageQuality: true,
      preloadScreens: false,
      exportVideoQuality: '1080p',
      performanceMode: 'seimbang',
      lastBenchmarkResult: 'Mode Seimbang (60-90 fps)',
    ));
  }

  Future<void> applyMaxPerformance() async {
    await update(state.copyWith(
      glassStyleMode: 'kaca',
      glassBlur: true,
      glassLens: true,
      lyricsLineBlur: true,
      animatedCover: true,
      smoothAnimations: true,
      highRefreshRate: true,
      highImageQuality: true,
      preloadScreens: true,
      exportVideoQuality: '1080p',
      performanceMode: 'maksimal',
      lastBenchmarkResult: 'Cocok Maksimal, 120 fps',
    ));
  }

  Future<void> applyDiPreset(String preset) async {
    switch (preset) {
      case 'Siang':
        await update(state.copyWith(
          dynamicIslandPreset: preset,
          diSurfaceStyle: 'putih',
          diGlowPercent: 40,
          diRimLight: false,
        ));
        break;
      case 'Embun':
        await update(state.copyWith(
          dynamicIslandPreset: preset,
          diSurfaceStyle: 'buram',
          diGlowPercent: 75,
          diRimLight: true,
        ));
        break;
      case 'Kristal':
        await update(state.copyWith(
          dynamicIslandPreset: preset,
          diSurfaceStyle: 'bening',
          diGlowPercent: 90,
          diRimLight: true,
        ));
        break;
      case 'Senja':
        await update(state.copyWith(
          dynamicIslandPreset: preset,
          diSurfaceStyle: 'gradasi',
          diGlowPercent: 100,
          diRimLight: true,
        ));
        break;
      default: // Malam
        await update(state.copyWith(
          dynamicIslandPreset: 'Malam',
          diSurfaceStyle: 'hitam',
          diGlowPercent: 100,
          diRimLight: true,
        ));
        break;
    }
  }

  Future<void> resetDynamicIsland() async {
    await update(state.copyWith(
      dynamicIslandPreset: 'Malam',
      diSurfaceStyle: 'hitam',
      diRimLight: true,
      diEqColorMode: 'aksen',
      diBorderMode: 'oto',
      diGlowPercent: 100,
      diGlowColorMode: 'aksen',
      diOpacityPercent: 0,
      diShowCover: true,
      diCapsuleTextMode: 'lirik',
      diShowEq: true,
      diEqShape: 'gelombang',
      diCapsuleWidthDp: 264,
      diCapsuleHeightDp: 36,
      diDockTop: false,
      diCoverSpin: true,
      diCoverShape: 'kotak',
      diSwipeTrack: true,
      diCardStyle: 'Kartu',
      diCardLayout: 'kartu',
      diCardWidthDp: 344,
      diCardRadiusMode: 'besar',
      diCardShowArtist: true,
      diCardShowLyrics: true,
      diCardShowTime: true,
      diCardShowPlayBtn: true,
      diCardShowLikeBtn: true,
      diCardShowVolume: false,
      diCardIconStyle: 'isi',
      diOffsetY: 0,
      diRadiusDp: 24,
      diTapAction: 'buka_kartu',
      diAutoCloseSeconds: 5,
      diHapticOnTouch: true,
      diShowInLandscape: true,
      diShowInFullscreen: false,
    ));
  }

  Future<void> markBackupNow() async {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    await update(state.copyWith(lastBackupAt: 'Baru saja ($hh.$mm)'));
  }

  Future<void> runDeviceBenchmark() async {
    final sw = Stopwatch()..start();
    int acc = 0;
    for (int i = 0; i < 400000; i++) {
      acc += (i * 31) ^ (i >> 2);
    }
    sw.stop();
    if (acc == -1) return;
    final ms = sw.elapsedMilliseconds;
    if (ms <= 45) {
      await applyMaxPerformance();
      await update(state.copyWith(
        lastBenchmarkResult: 'Maksimal ($ms ms / uji render)',
      ));
    } else if (ms <= 90) {
      await applyBalancedPerformance();
      await update(state.copyWith(
        lastBenchmarkResult: 'Seimbang ($ms ms / uji render)',
      ));
    } else {
      await applyLiteMode();
      await update(state.copyWith(
        lastBenchmarkResult: 'Hemat ($ms ms / uji render)',
      ));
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

  final effectiveWeightIdx =
      settings.boldText ? 3 : settings.fontWeightIndex.clamp(0, 3);
  final FontWeight bodyWeight = [
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
  ][effectiveWeightIdx];

  final fontFamily =
      settings.fontFamilyName == 'Bawaan' ? null : settings.fontFamilyName;

  return ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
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
