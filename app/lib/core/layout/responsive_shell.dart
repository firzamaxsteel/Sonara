import 'dart:io' show Platform;
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/update_dialog.dart';
import '../services/update_service.dart';
import '../../features/desktop/desktop_experience.dart';
import '../../features/desktop/listen_together_screen.dart';
import '../../features/maps/map_screen.dart';
import '../../features/music/music_screens.dart';
import '../../features/music/search_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/study/study_screen.dart';
import '../services/audio_engine_service.dart';
import '../services/streak_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'curved_nav_bar.dart';
import 'dynamic_island_live.dart';
import '../theme/settings_provider.dart';
import '../theme/sonara_motion.dart';
import '../theme/sonara_tokens.dart';

class ResponsiveShell extends ConsumerStatefulWidget {
  const ResponsiveShell({super.key});

  @override
  ConsumerState<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends ConsumerState<ResponsiveShell> {
  int _selectedIndex = 0;
  bool _railHovered = false;
  bool _visitedPeta = false;
  bool _showDesktopNowPlaying = false;
  bool _showDesktopAmbientClock = false;
  bool _checkedStartupUpdate = false;

  static const String _lastTabPrefKey = 'sonara_last_tab_v1';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreStartupTab();
      _runStartupUpdateCheck();
    });
  }

  Future<void> _restoreStartupTab() async {
    if (!mounted) return;
    final settings = ref.read(sonaraSettingsProvider);
    int target = settings.startupTabIndex.clamp(0, 4);
    if (settings.resumeLastTab) {
      try {
        final prefs = await SharedPreferences.getInstance();
        target = prefs.getInt(_lastTabPrefKey) ?? target;
      } catch (_) {}
    }
    if (mounted && target != _selectedIndex) {
      setState(() => _selectedIndex = target);
    }
  }

  void _selectTab(int idx) {
    setState(() => _selectedIndex = idx);
    final settings = ref.read(sonaraSettingsProvider);
    if (settings.resumeLastTab) {
      SharedPreferences.getInstance()
          .then((prefs) => prefs.setInt(_lastTabPrefKey, idx))
          .catchError((_) => false);
    }
  }

  Future<void> _runStartupUpdateCheck() async {
    if (_checkedStartupUpdate || !mounted) return;
    _checkedStartupUpdate = true;
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    final api = ref.read(sonaraSettingsProvider).apiBaseUrl;
    await UpdateService.cleanupOldUpdateFiles();
    if (!mounted) return;
    final info = await UpdateService.checkForUpdates(api);
    if (!mounted || info == null || !info.hasUpdate) return;
    await showSonaraUpdateDialog(context, info);
  }

  static const int _mobilePetaIndex = 2;
  static const int _desktopPetaIndex = 3;

  // Mobile 5-slot bottom navigation: Home, Belajar, Peta, Pustaka, Profil
  static const _mobileTabs = [
    (icon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.school_rounded, label: 'Belajar'),
    (icon: Icons.map_rounded, label: 'Peta'),
    (icon: Icons.library_music_rounded, label: 'Pustaka'),
    (icon: Icons.person_rounded, label: 'Profil'),
  ];

  // Desktop left rail includes Dengar Bersama while preserving Belajar & Peta
  static const _desktopTabs = [
    (icon: Icons.home_rounded, label: 'Beranda'),
    (icon: Icons.school_rounded, label: 'Belajar'),
    (icon: Icons.search_rounded, label: 'Cari'),
    (icon: Icons.map_rounded, label: 'Peta'),
    (icon: Icons.library_music_rounded, label: 'Pustaka'),
    (icon: Icons.groups_rounded, label: 'Dengar Bersama'),
    (icon: Icons.person_rounded, label: 'Kamu'),
  ];

  Future<void> _createPlaylistDialog() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Playlist baru'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Nama playlist',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Buat'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      ref.read(audioEngineProvider.notifier).createPlaylist(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AudioState>(audioEngineProvider, (prev, next) {
      if (next.isPlaying && prev?.isPlaying != true) {
        ref.read(streakProvider.notifier).recordListenToday();
      }
    });
    final width = MediaQuery.of(context).size.width;
    final settings = ref.watch(sonaraSettingsProvider);
    final audio = ref.watch(audioEngineProvider);
    final isDesktop = width >= 1024;
    final maxIdx = isDesktop ? _desktopTabs.length - 1 : _mobileTabs.length - 1;
    final safeIndex = _selectedIndex.clamp(0, maxIdx);
    final isPeta = safeIndex == (isDesktop ? _desktopPetaIndex : _mobilePetaIndex);

    if (isPeta && !_visitedPeta) {
      _visitedPeta = true;
    }

    // Dynamic Island live visibility rule:
    // - On Peta: visible whenever enabled & a track exists (keeps map clean)
    // - On other tabs: floats at top when enabled & music is actively playing
    // - Respects diShowInLandscape on landscape mobile/tablet viewports
    final viewportSize = MediaQuery.of(context).size;
    final isLandscapeMobile =
        !isDesktop && viewportSize.width > viewportSize.height;
    final diAllowedOrientation = !isLandscapeMobile || settings.diShowInLandscape;
    final showDynamicIsland = settings.dynamicIslandEnabled &&
        audio.currentTrack != null &&
        diAllowedOrientation &&
        (isPeta || audio.isPlaying);
    final showBottomPlayer = !isPeta && audio.currentTrack != null;

    if (isDesktop) {
      final desktopPages = [
        DesktopHomeView(
          onOpenNowPlaying: () =>
              setState(() => _showDesktopNowPlaying = true),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(76, 56, 0, 86),
          child: StudyScreen(),
        ),
        SearchScreen(
          onOpenDesktopPlayer: () =>
              setState(() => _showDesktopNowPlaying = true),
        ),
        _visitedPeta ? const MapScreen() : const SizedBox.shrink(),
        DesktopPustakaView(
          onOpenNowPlaying: () =>
              setState(() => _showDesktopNowPlaying = true),
        ),
        const ListenTogetherScreen(),
        DesktopProfileView(
          onOpenSettings: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ),
        ),
      ];

      return Scaffold(
        body: DesktopAtmosphericBackdrop(
          track: audio.currentTrack,
          enabled: settings.dynamicCoverInMusic && !isPeta,
          child: Stack(
            children: [
              if (!isPeta)
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: kSonaraSmoothOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.015),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey('desk_tab_$safeIndex'),
                    child: desktopPages[safeIndex],
                  ),
                ),
              if (_visitedPeta)
                Offstage(
                  offstage: !isPeta,
                  child: const MapScreen(),
                ),

              // Desktop Top Bar (hidden on Peta so map stays full-bleed)
              if (!isPeta)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: DesktopTopBar(
                    onTapSearch: () => setState(() => _selectedIndex = 2),
                    onTapProfile: () => setState(() => _selectedIndex = 6),
                    onToggleTheme: () => ref
                        .read(sonaraSettingsProvider.notifier)
                        .toggleDarkLight(Theme.of(context).brightness),
                  ),
                ),

              // Dynamic Island on Peta
              if (showDynamicIsland)
                Positioned(
                  top: settings.diDockTop ? 0 : (8 + settings.diOffsetY),
                  left: 0,
                  right: 0,
                  child: Center(
                    child: SafeArea(
                      bottom: false,
                      child: SonaraDynamicIslandLive(
                        onOpenPlayer: () =>
                            setState(() => _showDesktopNowPlaying = true),
                      ),
                    ),
                  ),
                ),

              // Desktop Centered Floating Bottom Player Bar (clean Apple Music dock)
              if (showBottomPlayer)
                Positioned(
                  left: 96,
                  right: 28,
                  bottom: 16,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: _DesktopBottomPlayerBar(
                        track: audio.currentTrack!,
                        isPlaying: audio.isPlaying,
                        progress: audio.duration.inMilliseconds > 0
                            ? (audio.position.inMilliseconds /
                                    audio.duration.inMilliseconds)
                                .clamp(0.0, 1.0)
                            : 0.0,
                        glassBlur: settings.glassBlur,
                        autoMixEnabled: settings.autoMixEnabled,
                        onTapTrack: () =>
                            setState(() => _showDesktopNowPlaying = true),
                        onPrev: () => ref
                            .read(audioEngineProvider.notifier)
                            .playPrevious(),
                        onTogglePlay: () => ref
                            .read(audioEngineProvider.notifier)
                            .togglePlayPause(),
                        onNext: () =>
                            ref.read(audioEngineProvider.notifier).playNext(),
                        onOpenAmbient: () =>
                            setState(() => _showDesktopAmbientClock = true),
                        onToggleAutoMix: () => ref
                            .read(sonaraSettingsProvider.notifier)
                            .update(settings.copyWith(
                                autoMixEnabled: !settings.autoMixEnabled)),
                        onOpenSettings: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const SettingsScreen()),
                        ),
                      ),
                    ),
                  ),
                ),

              // Desktop Left Floating Hover-Expand Rail + Playlists at Bottom
              Positioned(
                top: 60,
                bottom: 14,
                left: 12,
                child: MouseRegion(
                  onEnter: (_) => setState(() => _railHovered = true),
                  onExit: (_) => setState(() => _railHovered = false),
                  child: _DesktopHoverRail(
                    expanded: _railHovered,
                    glassBlur: settings.glassBlur,
                    selectedIndex: safeIndex,
                    playlists: audio.playlists,
                    onSelect: _selectTab,
                    onSelectPlaylist: (pl) {
                      final match = audio.library
                          .where((t) => pl.trackIds.contains(t.id))
                          .toList();
                      if (match.isNotEmpty) {
                        ref
                            .read(audioEngineProvider.notifier)
                            .playTrack(match.first);
                      }
                      setState(() => _selectedIndex = 4);
                    },
                    onCreatePlaylist: _createPlaylistDialog,
                    onOpenSettings: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const SettingsScreen()),
                    ),
                  ),
                ),
              ),



              // Fullscreen Immersive Now Playing Overlay (triggered by clicking song card)
              AnimatedSwitcher(
                duration: Duration(
                    milliseconds: _showDesktopNowPlaying ? 250 : 150),
                switchInCurve: kSonaraSmoothOut,
                switchOutCurve: Curves.easeIn,
                child: _showDesktopNowPlaying
                    ? DesktopNowPlayingOverlay(
                        key: const ValueKey('desktop_now_playing'),
                        onClose: () =>
                            setState(() => _showDesktopNowPlaying = false),
                        onOpenAmbientClock: () => setState(() {
                          _showDesktopAmbientClock = true;
                        }),
                      )
                    : const SizedBox.shrink(),
              ),

              // Mandatory Fullscreen Ambient Clock Mode Overlay
              AnimatedSwitcher(
                duration: Duration(
                    milliseconds: _showDesktopAmbientClock ? 250 : 150),
                switchInCurve: kSonaraSmoothOut,
                switchOutCurve: Curves.easeIn,
                child: _showDesktopAmbientClock
                    ? DesktopAmbientClockOverlay(
                        key: const ValueKey('desktop_ambient_clock'),
                        onClose: () =>
                            setState(() => _showDesktopAmbientClock = false),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }

    // Mobile & Tablet Layout (6-slot navigation strictly preserved, fluid motion upgraded)
    final mobilePages = [
      const BerandaScreen(),
      const StudyScreen(),
      const SizedBox.shrink(),
      const PustakaScreen(),
      const ProfileScreen(),
    ];

    final trackProgress = audio.duration.inMilliseconds > 0
        ? (audio.position.inMilliseconds / audio.duration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;

    final content = Stack(
      children: [
        if (!isPeta)
          TweenAnimationBuilder<double>(
            key: ValueKey('mob_tab_anim_$safeIndex'),
            tween: Tween<double>(
              begin: settings.smoothAnimations ? 0.0 : 1.0,
              end: 1.0,
            ),
            duration: const Duration(milliseconds: 280),
            curve: SonaraMotion.sheetIn,
            builder: (context, t, child) => Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 10),
                child: Transform.scale(
                  scale: 0.985 + (t * 0.015),
                  child: child,
                ),
              ),
            ),
            child: IndexedStack(
              index: safeIndex,
              children: mobilePages,
            ),
          ),
        if (_visitedPeta)
          Offstage(
            offstage: !isPeta,
            child: const MapScreen(),
          ),
        // Bottom readability fade mask behind floating mini-player & glass dock
        if (!isPeta && width < 640)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: showBottomPlayer ? 156 : 104,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      alphaColor(Theme.of(context).scaffoldBackgroundColor, 0.0),
                      alphaColor(
                        Theme.of(context).scaffoldBackgroundColor,
                        0.82,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (showDynamicIsland)
          Positioned(
            top: settings.diDockTop ? 0 : (8 + settings.diOffsetY),
            left: 0,
            right: 0,
            child: Center(
              child: SafeArea(
                bottom: false,
                child: SonaraDynamicIslandLive(
                  onOpenPlayer: () => showNowPlayingSheet(context),
                ),
              ),
            ),
          ),
        if (showBottomPlayer)
          Positioned(
            left: 12,
            right: 12,
            bottom: width < 640 ? 84 : 16,
            child: SafeArea(
              top: false,
              bottom: width >= 640,
              child: _FloatingMiniPlayer(
                track: audio.currentTrack!,
                isPlaying: audio.isPlaying,
                isFavorite: audio.isFavorite(audio.currentTrack!.id),
                progress: trackProgress,
                glassStyle: settings.glassMiniPlayer && settings.glassBlur,
                materialMode: settings.miniPlayerMaterial,
                onTap: () => showNowPlayingSheet(context),
                onToggle: () =>
                    ref.read(audioEngineProvider.notifier).togglePlayPause(),
                onToggleFavorite: () => ref
                    .read(audioEngineProvider.notifier)
                    .toggleFavorite(audio.currentTrack!.id),
                onNext: () =>
                    ref.read(audioEngineProvider.notifier).playNext(),
                onPrevious: () =>
                    ref.read(audioEngineProvider.notifier).playPrevious(),
              ),
            ),
          ),
      ],
    );

    if (width >= 640) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: safeIndex,
              onDestinationSelected: _selectTab,
              labelType: NavigationRailLabelType.all,
              destinations: _mobileTabs
                  .map(
                    (t) => NavigationRailDestination(
                      icon: Icon(t.icon),
                      label: Text(t.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          content,
          Positioned(
            left: 12,
            right: 12,
            bottom: 10,
            child: SafeArea(
              top: false,
              child: SonaraCurvedNavBar(
                selectedIndex: safeIndex,
                glassBlur: settings.glassBlur,
                labelMode: settings.navTabLabelMode,
                ambientTint: audio.currentTrack != null
                    ? Color(audio.currentTrack!.accentHex)
                    : null,
                onSelect: _selectTab,
                items: _mobileTabs
                    .map((t) => CurvedNavItem(icon: t.icon, label: t.label))
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopHoverRail extends StatelessWidget {
  final bool expanded;
  final bool glassBlur;
  final int selectedIndex;
  final List<SonaraPlaylist> playlists;
  final ValueChanged<int> onSelect;
  final ValueChanged<SonaraPlaylist> onSelectPlaylist;
  final VoidCallback onCreatePlaylist;
  final VoidCallback onOpenSettings;

  const _DesktopHoverRail({
    required this.expanded,
    required this.glassBlur,
    required this.selectedIndex,
    required this.playlists,
    required this.onSelect,
    required this.onSelectPlaylist,
    required this.onCreatePlaylist,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sigma = glassBlur ? 24.0 : 0.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: AnimatedContainer(
      duration: Duration(milliseconds: expanded ? 240 : 150),
      curve: kSonaraSmoothOut,
      width: expanded ? 220 : 62,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: isDark
            ? alphaColor(const Color(0xFF14151B), 0.66)
            : alphaColor(Colors.white, 0.78),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? alphaColor(Colors.white, 0.10)
              : alphaColor(Colors.black, 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: alphaColor(Colors.black, isDark ? 0.34 : 0.10),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
              child: Text(
                'Menu',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: alphaColor(scheme.onSurface, 0.48),
                ),
              ),
            ),
          // Smooth Sliding Rounded Pill Navigation Items (macOS / Desktop)
          Builder(
            builder: (context) {
              const double itemHeight = 40.0;
              const double itemGap = 4.0;
              const double step = itemHeight + itemGap;
              final count = _ResponsiveShellState._desktopTabs.length;
              final safeIdx = selectedIndex.clamp(0, count - 1);
              final totalH = count * step - itemGap;
              final accent = scheme.primary;

              return SizedBox(
                height: totalH,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Sliding rounded glass pill
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 340),
                      curve: SonaraMotion.spring,
                      top: safeIdx * step,
                      left: 0,
                      right: 0,
                      height: itemHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isDark
                                ? [
                                    Color.alphaBlend(
                                      alphaColor(accent, 0.34),
                                      alphaColor(Colors.white, 0.16),
                                    ),
                                    Color.alphaBlend(
                                      alphaColor(accent, 0.18),
                                      alphaColor(Colors.white, 0.06),
                                    ),
                                  ]
                                : [
                                    Color.alphaBlend(
                                      alphaColor(accent, 0.18),
                                      alphaColor(Colors.white, 0.72),
                                    ),
                                    Color.alphaBlend(
                                      alphaColor(accent, 0.10),
                                      alphaColor(Colors.white, 0.44),
                                    ),
                                  ],
                          ),
                          border: Border.all(
                            color: alphaColor(
                              isDark ? Colors.white : accent,
                              isDark ? 0.24 : 0.28,
                            ),
                            width: 0.9,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: alphaColor(accent, isDark ? 0.28 : 0.14),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Luminous vertical edge indicator bar on the left edge
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 340),
                      curve: SonaraMotion.spring,
                      top: safeIdx * step + 9,
                      left: -8,
                      width: 3.5,
                      height: itemHeight - 18,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: alphaColor(accent, 0.75),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Clickable menu rows
                    Column(
                      children: List.generate(count, (i) {
                        final t = _ResponsiveShellState._desktopTabs[i];
                        final active = i == safeIdx;
                        final fg = active
                            ? (isDark ? Colors.white : accent)
                            : alphaColor(scheme.onSurface, 0.78);
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: i == count - 1 ? 0 : itemGap,
                          ),
                          child: SizedBox(
                            height: itemHeight,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () {
                                if (!active) {
                                  HapticFeedback.selectionClick();
                                }
                                onSelect(i);
                              },
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: expanded ? 12 : 0,
                                ),
                                child: Row(
                                  mainAxisAlignment: expanded
                                      ? MainAxisAlignment.start
                                      : MainAxisAlignment.center,
                                  children: [
                                    AnimatedScale(
                                      scale: active ? 1.08 : 0.96,
                                      duration:
                                          const Duration(milliseconds: 240),
                                      curve: SonaraMotion.spring,
                                      child: Icon(t.icon, size: 19, color: fg),
                                    ),
                                    if (expanded) ...[
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          t.label,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: active
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: fg,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 4),

          // Pengaturan row
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onOpenSettings,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: expanded ? 12 : 0,
                vertical: 9,
              ),
              child: Row(
                mainAxisAlignment: expanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  Icon(Icons.settings_rounded,
                      size: 19, color: scheme.onSurface),
                  if (expanded) ...[
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Pengaturan',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1),
          ),

          // Bottom Section: User Playlists + "+ Playlist baru" (matches video 00:04, 00:25, 00:52)
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final pl in playlists)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onSelectPlaylist(pl),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: expanded ? 8 : 0,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisAlignment: expanded
                            ? MainAxisAlignment.start
                            : MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: Color(pl.accentHex),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.queue_music_rounded,
                                color: Colors.white, size: 15),
                          ),
                          if (expanded) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                pl.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onCreatePlaylist,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: expanded ? 8 : 0,
                      vertical: 7,
                    ),
                    child: Row(
                      mainAxisAlignment: expanded
                          ? MainAxisAlignment.start
                          : MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_rounded,
                            size: 19, color: scheme.primary),
                        if (expanded) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Playlist baru',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
      ),
    );
  }
}

class _DesktopBottomPlayerBar extends StatelessWidget {
  final SonaraTrack track;
  final bool isPlaying;
  final double progress;
  final bool glassBlur;
  final bool autoMixEnabled;
  final VoidCallback onTapTrack;
  final VoidCallback onPrev;
  final VoidCallback onTogglePlay;
  final VoidCallback onNext;
  final VoidCallback onOpenAmbient;
  final VoidCallback onToggleAutoMix;
  final VoidCallback onOpenSettings;

  const _DesktopBottomPlayerBar({
    required this.track,
    required this.isPlaying,
    required this.progress,
    required this.glassBlur,
    required this.autoMixEnabled,
    required this.onTapTrack,
    required this.onPrev,
    required this.onTogglePlay,
    required this.onNext,
    required this.onOpenAmbient,
    required this.onToggleAutoMix,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sigma = glassBlur ? 24.0 : 0.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
      decoration: BoxDecoration(
        color: isDark
            ? alphaColor(const Color(0xFF14151B), 0.72)
            : alphaColor(Colors.white, 0.84),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? alphaColor(Colors.white, 0.12)
              : alphaColor(Colors.black, 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: alphaColor(Colors.black, isDark ? 0.36 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTapTrack,
              borderRadius: BorderRadius.circular(14),
              child: Row(
                children: [
                  SizedBox(
                    width: 42,
                    height: 42,
                    child: SonaraArtworkBox(
                      artworkUrl: track.artworkUrl,
                      accentHex: track.accentHex,
                      borderRadius: 10,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sebelumnya',
            onPressed: onPrev,
            icon: const Icon(Icons.skip_previous_rounded),
          ),
          IconButton.filled(
            onPressed: onTogglePlay,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                key: ValueKey(isPlaying),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Berikutnya',
            onPressed: onNext,
            icon: const Icon(Icons.skip_next_rounded),
          ),
          const SizedBox(width: 6),
          ActionChip(
            label: Text(
              autoMixEnabled ? 'Mixing' : 'AutoMix',
              style:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
            backgroundColor:
                autoMixEnabled ? alphaColor(scheme.primary, 0.18) : null,
            onPressed: onToggleAutoMix,
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Mode Jam Ambient',
            onPressed: onOpenAmbient,
            icon: Icon(Icons.schedule_rounded, color: scheme.primary),
          ),
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: onOpenSettings,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
          ),
          ClipRRect(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 2.5,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
            ),
          ),
        ],
      ),
    ),
      ),
    );
  }
}

class _FloatingMiniPlayer extends StatelessWidget {
  final SonaraTrack track;
  final bool isPlaying;
  final bool isFavorite;
  final double progress;
  final bool glassStyle;
  final String materialMode; // 'kaca' | 'polos' | 'warna_lagu' | 'sampul' | 'malam'
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onToggleFavorite;
  final VoidCallback onNext;
  final VoidCallback? onPrevious;

  const _FloatingMiniPlayer({
    required this.track,
    required this.isPlaying,
    required this.isFavorite,
    required this.progress,
    required this.glassStyle,
    this.materialMode = 'kaca',
    required this.onTap,
    required this.onToggle,
    required this.onToggleFavorite,
    required this.onNext,
    this.onPrevious,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = Color(track.accentHex);
    final forceDarkInk = materialMode == 'malam' ||
        materialMode == 'sampul' ||
        materialMode == 'warna_lagu';
    final useLightFg = isDark || forceDarkInk;
    final ink = useLightFg ? Colors.white : const Color(0xFF111318);
    final sub = useLightFg ? Colors.white70 : const Color(0xFF646B7A);

    final Color bg;
    switch (materialMode) {
      case 'malam':
        bg = const Color(0xF20C0E14);
        break;
      case 'warna_lagu':
        bg = Color.alphaBlend(
          alphaColor(trackColor, 0.36),
          const Color(0xEE14161F),
        );
        break;
      case 'sampul':
        bg = const Color(0xBB12141C);
        break;
      case 'polos':
        bg = isDark ? const Color(0xFF191C26) : Colors.white;
        break;
      case 'kaca':
      default:
        bg = isDark
            ? Color.alphaBlend(
                alphaColor(trackColor, 0.12),
                alphaColor(const Color(0xFF1A1D27), glassStyle ? 0.74 : 0.96),
              )
            : Color.alphaBlend(
                alphaColor(trackColor, 0.07),
                alphaColor(Colors.white, glassStyle ? 0.82 : 0.98),
              );
    }

    final sigma =
        (glassStyle && (materialMode == 'kaca' || materialMode == 'sampul'))
            ? 26.0
            : 0.0;

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final vx = d.primaryVelocity ?? 0;
        if (vx < -360) {
          HapticFeedback.lightImpact();
          onNext();
        } else if (vx > 360 && onPrevious != null) {
          HapticFeedback.lightImpact();
          onPrevious!();
        }
      },
      child: SonaraPressable(
        onTap: onTap,
        hoverScale: 1.008,
        pressScale: 0.982,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: alphaColor(
                  Colors.black,
                  (isDark || forceDarkInk) ? 0.34 : 0.10,
                ),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: Stack(
                children: [
                  if (materialMode == 'sampul' &&
                      track.artworkUrl != null &&
                      track.artworkUrl!.isNotEmpty)
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0.42,
                        child: Image.network(
                          track.artworkUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: useLightFg
                            ? alphaColor(Colors.white, 0.15)
                            : alphaColor(Colors.white, 0.92),
                        width: 0.9,
                      ),
                    ),
                    child: Row(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 42,
                              height: 42,
                              child: SonaraArtworkBox(
                                artworkUrl: track.artworkUrl,
                                accentHex: track.accentHex,
                                borderRadius: 999,
                                iconSize: 18,
                              ),
                            ),
                            if (isPlaying)
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: alphaColor(Colors.black, 0.28),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: SonaraMiniEqBars(
                                    isPlaying: isPlaying,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  letterSpacing: -0.15,
                                ),
                              ),
                              Text(
                                track.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: sub, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: isFavorite ? 'Hapus favorit' : 'Sukai lagu',
                          icon: Icon(
                            isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 20,
                            color: isFavorite ? trackColor : ink,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            onToggleFavorite();
                          },
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: isPlaying ? 'Jeda' : 'Putar',
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 26,
                            color: ink,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            onToggle();
                          },
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Lagu berikutnya',
                          icon: Icon(
                            Icons.fast_forward_rounded,
                            size: 22,
                            color: ink,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            onNext();
                          },
                        ),
                      ],
                    ),
                  ),
                  // Subtle bottom progress hairline inside capsule
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 0,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: SizedBox(
                        height: 2.2,
                        child: LinearProgressIndicator(
                          value: progress.clamp(0.0, 1.0),
                          backgroundColor: alphaColor(ink, 0.10),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            useLightFg ? Colors.white70 : trackColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
