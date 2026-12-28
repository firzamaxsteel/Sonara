import 'dart:io' show Platform;
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
  bool _mobileNavCollapsed = false;
  bool _showDesktopInspector = false;
  int _desktopInspectorTab = 0; // 0: Lirik, 1: Berikutnya, 2: Baru Diputar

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
    await UpdateService.getInstalledVersion();
    await UpdateService.cleanupOldUpdateFiles();
    if (!mounted) return;
    final info = await UpdateService.checkForUpdates(api);
    if (!mounted || info == null || !info.hasUpdate) return;
    await showSonaraUpdateDialog(context, info);
  }

  static const int _mobilePetaIndex = 2;
  static const int _desktopPetaIndex = 3;

  // Mobile iOS 28 5-slot bottom capsule + separate floating Cari button
  static const _mobileTabs = [
    (icon: Icons.home_rounded, label: 'Beranda'),
    (icon: Icons.school_rounded, label: 'Belajar'),
    (icon: Icons.map_rounded, label: 'Peta'),
    (icon: Icons.library_music_rounded, label: 'Pustaka'),
    (icon: Icons.person_rounded, label: 'Kamu'),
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

      return CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
              setState(() => _selectedIndex = 2),
          const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
              setState(() => _selectedIndex = 2),
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (_showDesktopAmbientClock) {
              setState(() => _showDesktopAmbientClock = false);
            } else if (_showDesktopNowPlaying) {
              setState(() => _showDesktopNowPlaying = false);
            } else if (_showDesktopInspector) {
              setState(() => _showDesktopInspector = false);
            }
          },
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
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

              // macOS Tahoe Right Collapsible Inspector Drawer (Lirik / Berikutnya / Baru Diputar)
              if (!isPeta && _showDesktopInspector)
                Positioned(
                  top: 60,
                  right: 14,
                  bottom: 92,
                  width: 320,
                  child: _DesktopInspectorDrawer(
                    audio: audio,
                    activeTab: _desktopInspectorTab,
                    glassBlur: settings.glassBlur,
                    onChangeTab: (idx) =>
                        setState(() => _desktopInspectorTab = idx),
                    onSelectTrack: (t) =>
                        ref.read(audioEngineProvider.notifier).playTrack(t),
                    onClose: () =>
                        setState(() => _showDesktopInspector = false),
                  ),
                ),

              // macOS Tahoe Centered Floating Control Bar (idle + active states)
              if (!isPeta)
                Positioned(
                  left: 96,
                  right: _showDesktopInspector ? 344 : 28,
                  bottom: 16,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 920),
                      child: _DesktopBottomPlayerBar(
                        track: audio.currentTrack,
                        isPlaying: audio.isPlaying,
                        progress: audio.duration.inMilliseconds > 0
                            ? (audio.position.inMilliseconds /
                                    audio.duration.inMilliseconds)
                                .clamp(0.0, 1.0)
                            : 0.0,
                        codecBadge: audio.activeStreamCodec,
                        glassBlur: settings.glassBlur,
                        autoMixEnabled: settings.autoMixEnabled,
                        inspectorOpen: _showDesktopInspector,
                        inspectorTab: _desktopInspectorTab,
                        onTapTrack: audio.currentTrack == null
                            ? () => setState(() => _selectedIndex = 2)
                            : () =>
                                setState(() => _showDesktopNowPlaying = true),
                        onPrev: () => ref
                            .read(audioEngineProvider.notifier)
                            .playPrevious(),
                        onTogglePlay: () => ref
                            .read(audioEngineProvider.notifier)
                            .togglePlayPause(),
                        onNext: () =>
                            ref.read(audioEngineProvider.notifier).playNext(),
                        onToggleLyricsDrawer: () => setState(() {
                          if (_showDesktopInspector && _desktopInspectorTab == 0) {
                            _showDesktopInspector = false;
                          } else {
                            _showDesktopInspector = true;
                            _desktopInspectorTab = 0;
                          }
                        }),
                        onToggleQueueDrawer: () => setState(() {
                          if (_showDesktopInspector && _desktopInspectorTab == 1) {
                            _showDesktopInspector = false;
                          } else {
                            _showDesktopInspector = true;
                            _desktopInspectorTab = 1;
                          }
                        }),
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
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: SonaraMotion.smoothOut,
            left: (width < 640 && _mobileNavCollapsed) ? 74 : 12,
            right: (width < 640 && _mobileNavCollapsed) ? 74 : 12,
            bottom: width < 640 ? (_mobileNavCollapsed ? 10 : 84) : 16,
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
      body: NotificationListener<UserScrollNotification>(
        onNotification: (notif) {
          if (!settings.collapseBarOnScroll || isPeta) {
            if (_mobileNavCollapsed) {
              setState(() => _mobileNavCollapsed = false);
            }
            return false;
          }
          if (notif.direction == ScrollDirection.reverse && !_mobileNavCollapsed) {
            setState(() => _mobileNavCollapsed = true);
          } else if (notif.direction == ScrollDirection.forward && _mobileNavCollapsed) {
            setState(() => _mobileNavCollapsed = false);
          }
          return false;
        },
        child: Stack(
          children: [
            content,
            // iOS 28 Floating Capsule Nav Bar + Separate Circular Liquid Glass Cari Button
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    if (_mobileNavCollapsed)
                      _GlassCircleDockButton(
                        icon: _mobileTabs[safeIndex].icon,
                        tooltip: 'Buka bilah tab',
                        glassBlur: settings.glassBlur,
                        accent: Theme.of(context).colorScheme.primary,
                        onTap: () =>
                            setState(() => _mobileNavCollapsed = false),
                      )
                    else
                      Expanded(
                        child: SonaraCurvedNavBar(
                          selectedIndex: safeIndex,
                          glassBlur: settings.glassBlur,
                          labelMode: settings.navTabLabelMode,
                          ambientTint: audio.currentTrack != null
                              ? Color(audio.currentTrack!.accentHex)
                              : null,
                          onSelect: (idx) {
                            if (_mobileNavCollapsed) {
                              setState(() => _mobileNavCollapsed = false);
                            }
                            _selectTab(idx);
                          },
                          items: _mobileTabs
                              .map((t) =>
                                  CurvedNavItem(icon: t.icon, label: t.label))
                              .toList(),
                        ),
                      ),
                    if (_mobileNavCollapsed) const Spacer(),
                    const SizedBox(width: 10),
                    _GlassCircleDockButton(
                      icon: Icons.search_rounded,
                      tooltip: 'Cari',
                      glassBlur: settings.glassBlur,
                      accent: Theme.of(context).colorScheme.primary,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SearchScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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

class _GlassCircleDockButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool glassBlur;
  final Color accent;
  final VoidCallback onTap;

  const _GlassCircleDockButton({
    required this.icon,
    required this.tooltip,
    required this.glassBlur,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sigma = glassBlur ? 26.0 : 0.0;
    return Tooltip(
      message: tooltip,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          customBorder: const CircleBorder(),
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? alphaColor(const Color(0xFF141522), glassBlur ? 0.74 : 0.96)
                      : alphaColor(Colors.white, glassBlur ? 0.84 : 0.98),
                  border: Border.all(
                    color: isDark
                        ? alphaColor(Colors.white, 0.18)
                        : alphaColor(Colors.white, 0.94),
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: alphaColor(Colors.black, isDark ? 0.36 : 0.10),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  size: 23,
                  color: isDark ? Colors.white : accent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopInspectorDrawer extends StatelessWidget {
  final AudioState audio;
  final int activeTab;
  final bool glassBlur;
  final ValueChanged<int> onChangeTab;
  final ValueChanged<SonaraTrack> onSelectTrack;
  final VoidCallback onClose;

  const _DesktopInspectorDrawer({
    required this.audio,
    required this.activeTab,
    required this.glassBlur,
    required this.onChangeTab,
    required this.onSelectTrack,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final sigma = glassBlur ? 26.0 : 0.0;
    final recent = ([...audio.library]..sort((a, b) => b.playCount.compareTo(a.playCount)))
        .where((t) => t.playCount > 0)
        .toList();

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          decoration: BoxDecoration(
            color: isDark
                ? alphaColor(const Color(0xFF141620), 0.82)
                : alphaColor(Colors.white, 0.88),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isDark
                  ? alphaColor(Colors.white, 0.12)
                  : alphaColor(Colors.black, 0.08),
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<int>(
                        showSelectedIcon: false,
                        style: SegmentedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          textStyle: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        segments: const [
                          ButtonSegment(value: 0, label: Text('Lirik')),
                          ButtonSegment(value: 1, label: Text('Berikutnya')),
                          ButtonSegment(value: 2, label: Text('Riwayat')),
                        ],
                        selected: {activeTab},
                        onSelectionChanged: (s) => onChangeTab(s.first),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup laci (Esc)',
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: activeTab == 0
                    ? _buildLyricsList(context, scheme)
                    : activeTab == 1
                        ? _buildTrackList(
                            context,
                            audio.queue,
                            'Antrean masih kosong. Putar lagu untuk mengisi daftar Berikutnya.',
                          )
                        : _buildTrackList(
                            context,
                            recent,
                            'Belum ada lagu yang baru diputar.',
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLyricsList(BuildContext context, ColorScheme scheme) {
    if (audio.loadingLyrics) {
      return const Center(child: CircularProgressIndicator());
    }
    if (audio.lyrics.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Lirik sinkron akan tampil di sini saat lagu diputar.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }
    int activeIdx = 0;
    final adjusted =
        audio.position + Duration(milliseconds: audio.lyricsOffsetMs);
    for (int i = 0; i < audio.lyrics.length; i++) {
      if (adjusted >= audio.lyrics[i].timestamp) activeIdx = i;
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: audio.lyrics.length,
      itemBuilder: (context, idx) {
        final line = audio.lyrics[idx];
        final isActive = idx == activeIdx;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                line.text,
                style: TextStyle(
                  fontSize: isActive ? 16 : 14,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                  color: isActive
                      ? scheme.onSurface
                      : alphaColor(scheme.onSurface, 0.45),
                ),
              ),
              if (line.translation != null && line.translation!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    line.translation!,
                    style: TextStyle(
                      fontSize: 12,
                      color: alphaColor(scheme.onSurface, 0.55),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTrackList(
    BuildContext context,
    List<SonaraTrack> items,
    String emptyMessage,
  ) {
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: items.length,
      itemBuilder: (context, idx) {
        final t = items[idx];
        final active = audio.currentTrack?.id == t.id;
        return Material(
          type: MaterialType.transparency,
          child: ListTile(
            dense: true,
            leading: SizedBox(
              width: 36,
              height: 36,
              child: SonaraArtworkBox(
                artworkUrl: t.artworkUrl,
                accentHex: t.accentHex,
                borderRadius: 8,
              ),
            ),
            title: Text(
              t.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            subtitle: Text(
              t.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => onSelectTrack(t),
          ),
        );
      },
    );
  }
}

class _DesktopBottomPlayerBar extends StatelessWidget {
  final SonaraTrack? track;
  final bool isPlaying;
  final double progress;
  final String codecBadge;
  final bool glassBlur;
  final bool autoMixEnabled;
  final bool inspectorOpen;
  final int inspectorTab;
  final VoidCallback onTapTrack;
  final VoidCallback onPrev;
  final VoidCallback onTogglePlay;
  final VoidCallback onNext;
  final VoidCallback onToggleLyricsDrawer;
  final VoidCallback onToggleQueueDrawer;
  final VoidCallback onOpenAmbient;
  final VoidCallback onToggleAutoMix;
  final VoidCallback onOpenSettings;

  const _DesktopBottomPlayerBar({
    required this.track,
    required this.isPlaying,
    required this.progress,
    required this.codecBadge,
    required this.glassBlur,
    required this.autoMixEnabled,
    required this.inspectorOpen,
    required this.inspectorTab,
    required this.onTapTrack,
    required this.onPrev,
    required this.onTogglePlay,
    required this.onNext,
    required this.onToggleLyricsDrawer,
    required this.onToggleQueueDrawer,
    required this.onOpenAmbient,
    required this.onToggleAutoMix,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sigma = glassBlur ? 26.0 : 0.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          decoration: BoxDecoration(
            color: isDark
                ? alphaColor(const Color(0xFF14151B), 0.76)
                : alphaColor(Colors.white, 0.86),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark
                  ? alphaColor(Colors.white, 0.14)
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
                              child: track != null
                                  ? SonaraArtworkBox(
                                      artworkUrl: track!.artworkUrl,
                                      accentHex: track!.accentHex,
                                      borderRadius: 10,
                                    )
                                  : Container(
                                      decoration: BoxDecoration(
                                        color: alphaColor(scheme.primary, 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.music_note_rounded,
                                        color: scheme.primary,
                                        size: 20,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    track?.title ?? 'Belum ada lagu diputar',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Text(
                                    track != null
                                        ? (codecBadge.isNotEmpty
                                            ? '${track!.artist} · $codecBadge'
                                            : track!.artist)
                                        : 'Tekan Ctrl+K untuk cari lagu',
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
                      onPressed: track == null ? null : onPrev,
                      icon: const Icon(Icons.skip_previous_rounded),
                    ),
                    IconButton.filled(
                      onPressed: track == null ? onTapTrack : onTogglePlay,
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        child: Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          key: ValueKey(isPlaying),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Berikutnya',
                      onPressed: track == null ? null : onNext,
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                    const SizedBox(width: 4),
                    ActionChip(
                      label: Text(
                        autoMixEnabled ? 'Mixing' : 'AutoMix',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                      backgroundColor: autoMixEnabled
                          ? alphaColor(scheme.primary, 0.18)
                          : null,
                      onPressed: onToggleAutoMix,
                    ),
                    IconButton(
                      tooltip: 'Laci Lirik',
                      onPressed: onToggleLyricsDrawer,
                      icon: Icon(
                        Icons.lyrics_outlined,
                        color: (inspectorOpen && inspectorTab == 0)
                            ? scheme.primary
                            : null,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Laci Antrean',
                      onPressed: onToggleQueueDrawer,
                      icon: Icon(
                        Icons.queue_music_rounded,
                        color: (inspectorOpen && inspectorTab == 1)
                            ? scheme.primary
                            : null,
                      ),
                    ),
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
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(24)),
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
