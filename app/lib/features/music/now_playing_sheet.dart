import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/audio_engine_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../../core/theme/sonara_ui.dart';
import '../desktop/desktop_experience.dart' show SonaraArtworkBox;
import 'player_3d_stage.dart';

void showNowPlayingSheet(BuildContext context) {
  Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 360),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, __, ___) => const NowPlayingSheet(),
      transitionsBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: SonaraMotion.smoothOut,
          reverseCurve: Curves.easeIn,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    ),
  );
}

class NowPlayingSheet extends ConsumerStatefulWidget {
  const NowPlayingSheet({super.key});

  @override
  ConsumerState<NowPlayingSheet> createState() => _NowPlayingSheetState();
}

class _NowPlayingSheetState extends ConsumerState<NowPlayingSheet> {
  bool _showLyricsPortrait = false;
  bool _ambientPomodoro = false;
  String _rightPaneMode = 'lirik'; // 'lirik' | 'antrean' | 'fokus'
  int _pomodoroSeconds = 25 * 60;
  Timer? _pomoTimer;
  bool _pomoRunning = false;
  double _dragDy = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final layout = ref.read(sonaraSettingsProvider).playerLayout;
      _applyOrientationForLayout(layout);
    });
  }

  void _applyOrientationForLayout(String layout) {
    final isHorizontal = layout == 'klasik' || layout == 'kartu_kaca';
    try {
      if (isHorizontal) {
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      } else {
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
        ]);
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      }
    } catch (_) {}
  }

  void _restoreOrientation() {
    try {
      SystemChrome.setPreferredOrientations(const []);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } catch (_) {}
  }

  void _switchPlayerLayout(String nextLayout) {
    HapticFeedback.selectionClick();
    final current = ref.read(sonaraSettingsProvider);
    ref
        .read(sonaraSettingsProvider.notifier)
        .update(current.copyWith(playerLayout: nextLayout));
    _applyOrientationForLayout(nextLayout);
  }

  void _showLayoutQuickPicker(BuildContext context, SonaraSettings settings) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151822),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const Text(
                'Mode Pemutar & Efek 3D',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pilih tata letak pemutar yang paling nyaman untukmu',
                style: TextStyle(color: Colors.white60, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _modeOptionCard(
                    ctx: ctx,
                    icon: Icons.stay_current_portrait_rounded,
                    label: 'Tegak',
                    sub: 'Vertikal penuh',
                    selected: settings.playerLayout == 'tegak',
                    onTap: () {
                      Navigator.pop(ctx);
                      _switchPlayerLayout('tegak');
                    },
                  ),
                  const SizedBox(width: 10),
                  _modeOptionCard(
                    ctx: ctx,
                    icon: Icons.view_sidebar_rounded,
                    label: 'Klasik',
                    sub: 'Horizontal 2 kolom',
                    selected: settings.playerLayout == 'klasik',
                    onTap: () {
                      Navigator.pop(ctx);
                      _switchPlayerLayout('klasik');
                    },
                  ),
                  const SizedBox(width: 10),
                  _modeOptionCard(
                    ctx: ctx,
                    icon: Icons.view_column_rounded,
                    label: 'Kartu Kaca',
                    sub: 'Spatial 3 kolom',
                    selected: settings.playerLayout == 'kartu_kaca',
                    onTap: () {
                      Navigator.pop(ctx);
                      _switchPlayerLayout('kartu_kaca');
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Consumer(
                builder: (_, ref, __) {
                  final s = ref.watch(sonaraSettingsProvider);
                  final n = ref.read(sonaraSettingsProvider.notifier);
                  return Column(
                    children: [
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Latar & Sampul 3D Interaktif',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: const Text(
                          'Gelombang ruang 3D & efek miring saat disentuh',
                          style: TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                        value: s.player3dMotion,
                        onChanged: (v) => n.update(s.copyWith(player3dMotion: v)),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Text(
                            'Bentuk Sampul',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          for (final st in const [
                            ('penuh', 'Penuh'),
                            ('kotak', 'Kotak'),
                            ('piringan', 'Piringan'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: ChoiceChip(
                                label: Text(st.$2),
                                selected: s.playerCoverStyle == st.$1,
                                onSelected: (_) => n.update(
                                  s.copyWith(playerCoverStyle: st.$1),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeOptionCard({
    required BuildContext ctx,
    required IconData icon,
    required String label,
    required String sub,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final accent = Theme.of(ctx).colorScheme.primary;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? alphaColor(accent, 0.22)
                : alphaColor(Colors.white, 0.07),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : alphaColor(Colors.white, 0.12),
              width: selected ? 1.4 : 0.8,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : Colors.white70,
                size: 22,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _togglePomodoro() {
    if (_pomoRunning) {
      _pomoTimer?.cancel();
      setState(() => _pomoRunning = false);
      return;
    }
    setState(() => _pomoRunning = true);
    _pomoTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_pomodoroSeconds <= 0) {
        _pomoTimer?.cancel();
        setState(() => _pomoRunning = false);
      } else {
        setState(() => _pomodoroSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _pomoTimer?.cancel();
    _restoreOrientation();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _closePlayer() {
    _restoreOrientation();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  String _layoutShortLabel(String layout) {
    switch (layout) {
      case 'kartu_kaca':
        return 'Kaca';
      case 'klasik':
        return 'Klasik';
      case 'tegak':
      default:
        return 'Tegak';
    }
  }

  Future<void> _showQueueSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF13151E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final audio = ref.watch(audioEngineProvider);
          final notifier = ref.read(audioEngineProvider.notifier);
          final scheme = Theme.of(ctx).colorScheme;
          return SafeArea(
            top: false,
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.84,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(top: 10, bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Antrean Putar',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${audio.queue.length} lagu berikutnya',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12.5,
                                fontFeatures: SonaraType.tabular,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: notifier.clearQueue,
                          child: const Text(
                            'Kosongkan',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: audio.shuffleEnabled
                                  ? alphaColor(scheme.primary, 0.28)
                                  : alphaColor(Colors.white, 0.08),
                              foregroundColor: audio.shuffleEnabled
                                  ? Colors.white
                                  : Colors.white70,
                            ),
                            onPressed: notifier.toggleShuffle,
                            icon: const Icon(Icons.shuffle_rounded, size: 18),
                            label: const Text('Acak'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: audio.repeatOne
                                  ? alphaColor(scheme.primary, 0.28)
                                  : alphaColor(Colors.white, 0.08),
                              foregroundColor: audio.repeatOne
                                  ? Colors.white
                                  : Colors.white70,
                            ),
                            onPressed: notifier.toggleRepeatOne,
                            icon: const Icon(Icons.repeat_rounded, size: 18),
                            label: const Text('Ulangi'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      itemCount: audio.queue.length,
                      itemBuilder: (_, idx) {
                        final t = audio.queue[idx];
                        final isActive = audio.currentTrack?.id == t.id;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          decoration: BoxDecoration(
                            color: isActive
                                ? alphaColor(Colors.white, 0.11)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: ListTile(
                            onTap: () {
                              notifier.playTrack(t);
                              Navigator.pop(ctx);
                            },
                            leading: SizedBox(
                              width: 44,
                              height: 44,
                              child: SonaraArtworkBox(
                                artworkUrl: t.artworkUrl,
                                accentHex: t.accentHex,
                                borderRadius: 10,
                              ),
                            ),
                            title: Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: isActive
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            subtitle: Text(
                              '${t.artist} · ${_fmt(t.duration)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                                fontFeatures: SonaraType.tabular,
                              ),
                            ),
                            trailing: isActive
                                ? SonaraMiniEqBars(
                                    isPlaying: audio.isPlaying,
                                    color: scheme.primary,
                                    size: 15,
                                  )
                                : Text(
                                    _fmt(t.duration),
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12,
                                      fontFeatures: SonaraType.tabular,
                                    ),
                                  ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final settings = ref.watch(sonaraSettingsProvider);
    final track = audio.currentTrack;
    final scheme = Theme.of(context).colorScheme;
    final accent = track != null ? Color(track.accentHex) : scheme.primary;
    final size = MediaQuery.of(context).size;
    final isLandscapeViewport = size.width > size.height;
    final wantsHorizontal = settings.playerLayout == 'klasik' ||
        settings.playerLayout == 'kartu_kaca';
    final rotateForPortrait =
        wantsHorizontal && !isLandscapeViewport && size.height >= 520;
    final useHorizontal = isLandscapeViewport || wantsHorizontal;
    final useKartuKaca = settings.playerLayout == 'kartu_kaca' ||
        (isLandscapeViewport && settings.playerLayout != 'klasik');

    final dragProgress = (_dragDy / 280).clamp(0.0, 1.0);
    final sheetScale = 1.0 - (dragProgress * 0.06);
    final sheetRadius = dragProgress * 32.0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        onVerticalDragUpdate: (d) {
          if (d.delta.dy > 0 || _dragDy > 0) {
            setState(() {
              _dragDy = (_dragDy + d.delta.dy).clamp(0.0, 340.0);
            });
          }
        },
        onVerticalDragEnd: (d) {
          if (_dragDy > 95 || (d.primaryVelocity ?? 0) > 620) {
            _dragDy = 0;
            _closePlayer();
          } else {
            setState(() => _dragDy = 0);
          }
        },
        child: AnimatedContainer(
          duration: Duration(milliseconds: _dragDy == 0 ? 220 : 0),
          curve: SonaraMotion.smoothOut,
          transform: Matrix4.identity()
            ..translate(0.0, _dragDy)
            ..scale(sheetScale, sheetScale),
          transformAlignment: Alignment.topCenter,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(sheetRadius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 3D Auvalys x iOS 27 Spatial Backdrop
                Sonara3dPlayerBackdrop(
                  track: track,
                  isPlaying: audio.isPlaying,
                  settings: settings,
                  accent: accent,
                ),
                SafeArea(
                  child: Column(
                    children: [
                      // Interactive top grab pill
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _closePlayer,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 4),
                          child: Center(
                            child: Container(
                              width: 42,
                              height: 4.5,
                              decoration: BoxDecoration(
                                color: alphaColor(Colors.white, 0.42),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: RotatedBox(
                          quarterTurns: rotateForPortrait ? 1 : 0,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            switchInCurve: SonaraMotion.smoothOut,
                            child: useHorizontal
                                ? (useKartuKaca
                                    ? KeyedSubtree(
                                        key: const ValueKey('mode_kartu_kaca'),
                                        child: _buildHorizontalKartuKaca(
                                          context,
                                          audio,
                                          settings,
                                          track,
                                          accent,
                                        ),
                                      )
                                    : KeyedSubtree(
                                        key: const ValueKey('mode_klasik'),
                                        child: _buildHorizontalKlasik(
                                          context,
                                          audio,
                                          settings,
                                          track,
                                          accent,
                                        ),
                                      ))
                                : KeyedSubtree(
                                    key: const ValueKey('mode_tegak'),
                                    child: _buildPortraitTegak(
                                      context,
                                      audio,
                                      settings,
                                      track,
                                      accent,
                                    ),
                                  ),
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
      ),
    );
  }

  // ==========================================================================
  // MODE 1: PEMUTAR TEGAK (VERTIKAL EDITORIAL + 3D STAGE)
  // ==========================================================================
  Widget _buildPortraitTegak(
    BuildContext context,
    AudioState audio,
    SonaraSettings settings,
    SonaraTrack? track,
    Color accent,
  ) {
    final notifier = ref.read(audioEngineProvider.notifier);
    final isFav = track != null && audio.isFavorite(track.id);

    final nextIdx = audio.queue.indexWhere((t) => t.id == track?.id);
    final nextTrack = (nextIdx >= 0 && nextIdx + 1 < audio.queue.length)
        ? audio.queue[nextIdx + 1]
        : (audio.queue.isNotEmpty ? audio.queue.first : null);

    String currentLyricLine = '';
    for (final line in audio.lyrics) {
      if (audio.position >= line.timestamp) currentLyricLine = line.text;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 14),
      child: Column(
        children: [
          // Top Header: Lagu|MV Switcher + Mode Switcher + Pomodoro + Sound Shape
          Row(
            children: [
              _buildAudioMvToggle(audio, notifier),
              const Spacer(),
              _glassTopPillButton(
                icon: Icons.layers_rounded,
                label: _layoutShortLabel(settings.playerLayout),
                onTap: () => _showLayoutQuickPicker(context, settings),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: alphaColor(Colors.white, 0.13),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: alphaColor(Colors.white, 0.16),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Fokus Pomodoro',
                      icon: Icon(
                        _ambientPomodoro
                            ? Icons.timer_rounded
                            : Icons.spa_outlined,
                        color: _ambientPomodoro ? accent : Colors.white,
                        size: 18,
                      ),
                      onPressed: () => setState(
                        () => _ambientPomodoro = !_ambientPomodoro,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Bentuk Suara & EQ',
                      icon: const Icon(
                        Icons.tune_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      onPressed: () => showSoundShapeModal(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Center Hero Stage: 3D Cover / Inline 16:9 MV (+ optional Lyrics below!) / Pomodoro
          Expanded(
            child: AnimatedSwitcher(
              duration: Duration(
                milliseconds: settings.smoothAnimations ? 280 : 0,
              ),
              switchInCurve: SonaraMotion.smoothOut,
              child: _ambientPomodoro
                  ? KeyedSubtree(
                      key: const ValueKey('p_ambient'),
                      child: _buildAmbientPomodoroView(accent),
                    )
                  : (audio.videoMode
                      ? KeyedSubtree(
                          key: ValueKey('p_mv_$_showLyricsPortrait'),
                          child: _showLyricsPortrait
                              ? Column(
                                  children: [
                                    ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxHeight: 205),
                                      child: SonaraInlineMvStage(
                                        track: track,
                                        controller: notifier.videoController,
                                        loadingMv: audio.loadingMv,
                                        accent: accent,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Expanded(
                                      child: _buildLyricsView(
                                        audio,
                                        settings,
                                        accent,
                                      ),
                                    ),
                                  ],
                                )
                              : SonaraInlineMvStage(
                                  track: track,
                                  controller: notifier.videoController,
                                  loadingMv: audio.loadingMv,
                                  accent: accent,
                                ),
                        )
                      : (_showLyricsPortrait
                          ? KeyedSubtree(
                              key: const ValueKey('p_lyrics'),
                              child: _buildLyricsView(audio, settings, accent),
                            )
                          : KeyedSubtree(
                              key: const ValueKey('p_art_3d'),
                              child: Sonara3dCoverStage(
                                track: track,
                                isPlaying: audio.isPlaying,
                                settings: settings,
                                accent: accent,
                                onSwipeNext: notifier.playNext,
                                onSwipePrev: notifier.playPrevious,
                              ),
                            ))),
            ),
          ),
          const SizedBox(height: 16),

          // Track Title, Artist & Tactile Favorite + Queue/Options
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track?.title ?? 'Pilih Lagu',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.45,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      track?.artist ?? 'Pustaka Sonara',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: alphaColor(Colors.white, 0.74),
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SonaraPressable(
                onTap: track == null
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        notifier.toggleFavorite(track.id);
                      },
                pressScale: 0.86,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isFav
                        ? alphaColor(accent, 0.24)
                        : alphaColor(Colors.white, 0.13),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isFav
                          ? alphaColor(accent, 0.55)
                          : alphaColor(Colors.white, 0.14),
                      width: 0.8,
                    ),
                  ),
                  child: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFav ? Colors.white : Colors.white70,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SonaraPressable(
                onTap: () => showSoundShapeModal(context),
                pressScale: 0.88,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: alphaColor(Colors.white, 0.13),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.more_horiz_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),

          if (settings.lyricsOnCover &&
              currentLyricLine.isNotEmpty &&
              !_showLyricsPortrait) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => setState(() => _showLyricsPortrait = true),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    currentLyricLine,
                    key: ValueKey('preview_$currentLyricLine'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: alphaColor(Colors.white, 0.86),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),

          // Multi-Style Interactive Scrubber (Batang / Gelombang / Garis + Reff)
          SonaraPlayerScrubber(
            position: audio.position,
            duration: audio.duration,
            reffStart: track?.reffStart,
            showReffMarker: settings.showReffMarker,
            barStyle: settings.playerBarStyle,
            isPlaying: audio.isPlaying,
            accent: accent,
            qualityBadge: '${settings.audioQuality} · ${settings.audioPrecision}',
            onSeek: notifier.seek,
            onTapReff: notifier.jumpToReff,
          ),
          const SizedBox(height: 14),

          // Sculpted Apple Music x Sonara Transport Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Acak',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  notifier.toggleShuffle();
                },
                icon: Icon(
                  Icons.shuffle_rounded,
                  size: 22,
                  color: audio.shuffleEnabled ? Colors.white : Colors.white54,
                ),
              ),
              SonaraPressable(
                onTap: () {
                  HapticFeedback.lightImpact();
                  notifier.playPrevious();
                },
                pressScale: 0.88,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.fast_rewind_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
              SonaraPressable(
                onTap: () {
                  HapticFeedback.lightImpact();
                  notifier.togglePlayPause();
                },
                pressScale: 0.90,
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: alphaColor(accent, 0.34),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    audio.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: const Color(0xFF0E1016),
                    size: 38,
                  ),
                ),
              ),
              SonaraPressable(
                onTap: () {
                  HapticFeedback.lightImpact();
                  notifier.playNext();
                },
                pressScale: 0.88,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.fast_forward_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Ulangi satu lagu',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  notifier.toggleRepeatOne();
                },
                icon: Icon(
                  audio.repeatOne
                      ? Icons.repeat_one_rounded
                      : Icons.repeat_rounded,
                  size: 22,
                  color: audio.repeatOne ? Colors.white : Colors.white54,
                ),
              ),
            ],
          ),

          if (settings.showVolumeSliderInPlayer) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.volume_mute_rounded,
                  color: Colors.white60,
                  size: 18,
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 5.5),
                      overlayShape: SliderComponentShape.noOverlay,
                    ),
                    child: Slider(
                      value: audio.volume,
                      activeColor: Colors.white,
                      inactiveColor: alphaColor(Colors.white, 0.22),
                      onChanged: notifier.setVolume,
                    ),
                  ),
                ),
                const Icon(
                  Icons.volume_up_rounded,
                  color: Colors.white60,
                  size: 18,
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),

          // Bottom Apple Music Utility & Frosted Up-Next Capsule
          Row(
            children: [
              // Lyrics pill toggle
              SonaraPressable(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _ambientPomodoro = false;
                    _showLyricsPortrait = !_showLyricsPortrait;
                  });
                },
                pressScale: 0.92,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _showLyricsPortrait
                        ? Colors.white
                        : alphaColor(Colors.white, 0.12),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: alphaColor(Colors.white, 0.16),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lyrics_outlined,
                        size: 19,
                        color: _showLyricsPortrait
                            ? const Color(0xFF101218)
                            : Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Lirik',
                        style: TextStyle(
                          color: _showLyricsPortrait
                              ? const Color(0xFF101218)
                              : Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Frosted "Setelah ini" Queue bar
              Expanded(
                child: SonaraPressable(
                  onTap: () => _showQueueSheet(context),
                  pressScale: 0.97,
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: alphaColor(Colors.white, 0.12),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: alphaColor(Colors.white, 0.16),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        if (nextTrack != null) ...[
                          SizedBox(
                            width: 30,
                            height: 30,
                            child: SonaraArtworkBox(
                              artworkUrl: nextTrack.artworkUrl,
                              accentHex: nextTrack.accentHex,
                              borderRadius: 7,
                              iconSize: 14,
                            ),
                          ),
                          const SizedBox(width: 9),
                        ],
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Setelah ini',
                                style: TextStyle(
                                  color: alphaColor(Colors.white, 0.62),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                nextTrack?.title ?? 'Buka antrean lagu',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.queue_music_rounded,
                          color: Colors.white70,
                          size: 19,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // MODE 2: HORIZONTAL KLASIK (2 KOLOM STUDIO: KIRI STAGE+KONTROL, KANAN LIRIK)
  // ==========================================================================
  Widget _buildHorizontalKlasik(
    BuildContext context,
    AudioState audio,
    SonaraSettings settings,
    SonaraTrack? track,
    Color accent,
  ) {
    final notifier = ref.read(audioEngineProvider.notifier);
    final isFav = track != null && audio.isFavorite(track.id);

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 2, 22, 12),
      child: Row(
        children: [
          // LEFT PANE (45%): 3D Cover + Title + Multi-Style Scrubber + Transport
          Expanded(
            flex: 45,
            child: LayoutBuilder(
              builder: (context, box) {
                final compactHeight = box.maxHeight < 390;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _buildAudioMvToggle(audio, notifier),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: audio.videoMode
                          ? SonaraInlineMvStage(
                              track: track,
                              controller: notifier.videoController,
                              loadingMv: audio.loadingMv,
                              accent: accent,
                            )
                          : Sonara3dCoverStage(
                              track: track,
                              isPlaying: audio.isPlaying,
                              settings: settings,
                              accent: accent,
                              maxDimension: compactHeight ? 140 : 220,
                              onSwipeNext: notifier.playNext,
                              onSwipePrev: notifier.playPrevious,
                            ),
                    ),
                    SizedBox(height: compactHeight ? 8 : 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                track?.title ?? 'Pilih Lagu',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: compactHeight ? 16 : 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                track?.artist ?? 'Sonara',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: alphaColor(Colors.white, 0.72),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Sukai lagu',
                          onPressed: track != null
                              ? () => notifier.toggleFavorite(track.id)
                              : null,
                          icon: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFav ? accent : Colors.white70,
                            size: 20,
                          ),
                        ),
                        _glassTopPillButton(
                          icon: Icons.layers_rounded,
                          label: 'Klasik',
                          onTap: () =>
                              _showLayoutQuickPicker(context, settings),
                        ),
                      ],
                    ),
                    SizedBox(height: compactHeight ? 6 : 10),
                    SonaraPlayerScrubber(
                      position: audio.position,
                      duration: audio.duration,
                      reffStart: track?.reffStart,
                      showReffMarker: settings.showReffMarker,
                      barStyle: settings.playerBarStyle,
                      isPlaying: audio.isPlaying,
                      accent: accent,
                      qualityBadge: compactHeight
                          ? null
                          : '${settings.audioQuality} · ${settings.audioPrecision}',
                      onSeek: notifier.seek,
                      onTapReff: notifier.jumpToReff,
                    ),
                    SizedBox(height: compactHeight ? 4 : 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: notifier.toggleShuffle,
                          icon: Icon(
                            Icons.shuffle_rounded,
                            size: 19,
                            color: audio.shuffleEnabled
                                ? Colors.white
                                : Colors.white54,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: notifier.playPrevious,
                          icon: const Icon(
                            Icons.fast_rewind_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        SonaraPressable(
                          onTap: notifier.togglePlayPause,
                          pressScale: 0.9,
                          child: Container(
                            width: compactHeight ? 44 : 52,
                            height: compactHeight ? 44 : 52,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              audio.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: const Color(0xFF0E1016),
                              size: compactHeight ? 26 : 30,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: notifier.playNext,
                          icon: const Icon(
                            Icons.fast_forward_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: notifier.toggleRepeatOne,
                          icon: Icon(
                            audio.repeatOne
                                ? Icons.repeat_one_rounded
                                : Icons.repeat_rounded,
                            size: 19,
                            color:
                                audio.repeatOne ? Colors.white : Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: 22),

          // RIGHT PANE (55%): Frosted Glass Lyrics / Queue / Pomodoro Stage
          Expanded(
            flex: 55,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: settings.glassBlur ? 20 : 0,
                  sigmaY: settings.glassBlur ? 20 : 0,
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  decoration: BoxDecoration(
                    color: alphaColor(Colors.white, 0.08),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: alphaColor(Colors.white, 0.16),
                      width: 0.9,
                    ),
                  ),
                  child: _buildHorizontalRightColumn(
                    context,
                    audio,
                    settings,
                    accent,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // MODE 3: HORIZONTAL KARTU KACA (3 KOLOM SPATIAL GLASS + 3D STAGE)
  // ==========================================================================
  Widget _buildHorizontalKartuKaca(
    BuildContext context,
    AudioState audio,
    SonaraSettings settings,
    SonaraTrack? track,
    Color accent,
  ) {
    final notifier = ref.read(audioEngineProvider.notifier);
    final isFav = track != null && audio.isFavorite(track.id);
    final sigma = settings.glassBlur ? 28.0 : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // LEFT COLUMN (32%): Floating 3D Cover OR Inline 16:9 MV over 3D Aurora
          Expanded(
            flex: 32,
            child: audio.videoMode
                ? SonaraInlineMvStage(
                    track: track,
                    controller: notifier.videoController,
                    loadingMv: audio.loadingMv,
                    accent: accent,
                  )
                : Sonara3dCoverStage(
                    track: track,
                    isPlaying: audio.isPlaying,
                    settings: settings,
                    accent: accent,
                    onSwipeNext: notifier.playNext,
                    onSwipePrev: notifier.playPrevious,
                  ),
          ),
          const SizedBox(width: 16),

          // CENTER COLUMN (34%): Sculpted Liquid Glass Control Card
          Expanded(
            flex: 34,
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    decoration: BoxDecoration(
                      color: Color.alphaBlend(
                        alphaColor(accent, 0.14),
                        alphaColor(Colors.white, 0.15),
                      ),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: alphaColor(Colors.white, 0.28),
                        width: 1.0,
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          alphaColor(Colors.white, 0.22),
                          alphaColor(Colors.white, 0.06),
                        ],
                      ),
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top row inside Glass Card: Lagu|MV toggle + Mode switcher
                          Row(
                            children: [
                              _buildAudioMvToggle(
                                audio,
                                notifier,
                                compact: true,
                              ),
                              const Spacer(),
                              _glassTopPillButton(
                                icon: Icons.layers_rounded,
                                label: 'Kaca',
                                onTap: () =>
                                    _showLayoutQuickPicker(context, settings),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Track Title + Artist + Heart
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      track?.title ?? 'Pilih Lagu',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      track?.artist ?? 'Sonara',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: alphaColor(Colors.white, 0.78),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                onPressed: track != null
                                    ? () => notifier.toggleFavorite(track.id)
                                    : null,
                                icon: Icon(
                                  isFav
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 20,
                                  color: isFav ? Colors.white : Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Multi-Style Interactive Scrubber
                          SonaraPlayerScrubber(
                            position: audio.position,
                            duration: audio.duration,
                            reffStart: track?.reffStart,
                            showReffMarker: settings.showReffMarker,
                            barStyle: settings.playerBarStyle,
                            isPlaying: audio.isPlaying,
                            accent: accent,
                            onSeek: notifier.seek,
                            onTapReff: notifier.jumpToReff,
                          ),
                          const SizedBox(height: 10),

                          // Sculpted Glass Transport Row
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Acak',
                                  onPressed: notifier.toggleShuffle,
                                  icon: Icon(
                                    Icons.shuffle_rounded,
                                    size: 18,
                                    color: audio.shuffleEnabled
                                        ? Colors.white
                                        : Colors.white54,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: notifier.playPrevious,
                                  icon: const Icon(
                                    Icons.fast_rewind_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                SonaraPressable(
                                  onTap: notifier.togglePlayPause,
                                  pressScale: 0.90,
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: alphaColor(Colors.black, 0.24),
                                          blurRadius: 14,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      audio.isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: const Color(0xFF101218),
                                      size: 28,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: notifier.playNext,
                                  icon: const Icon(
                                    Icons.fast_forward_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Ulangi',
                                  onPressed: notifier.toggleRepeatOne,
                                  icon: Icon(
                                    audio.repeatOne
                                        ? Icons.repeat_one_rounded
                                        : Icons.repeat_rounded,
                                    size: 18,
                                    color: audio.repeatOne
                                        ? Colors.white
                                        : Colors.white54,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (settings.showVolumeSliderInPlayer) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.volume_down_rounded,
                                  size: 16,
                                  color: alphaColor(Colors.white, 0.72),
                                ),
                                Expanded(
                                  child: SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                      trackHeight: 3,
                                      thumbShape: const RoundSliderThumbShape(
                                        enabledThumbRadius: 5,
                                      ),
                                      overlayShape:
                                          SliderComponentShape.noOverlay,
                                    ),
                                    child: Slider(
                                      value: audio.volume,
                                      activeColor: Colors.white,
                                      inactiveColor:
                                          alphaColor(Colors.white, 0.24),
                                      onChanged: notifier.setVolume,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.volume_up_rounded,
                                  size: 16,
                                  color: alphaColor(Colors.white, 0.72),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // RIGHT COLUMN (34%): Time-Synced Frosted Lyrics / Queue
          Expanded(
            flex: 34,
            child: _buildHorizontalRightColumn(
              context,
              audio,
              settings,
              accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioMvToggle(
    AudioState audio,
    AudioEngineNotifier notifier, {
    bool compact = false,
  }) {
    return SizedBox(
      width: compact ? 116 : 132,
      child: SonaraSegmented<bool>(
        height: compact ? 28 : 32,
        onDark: true,
        segments: const [
          (false, 'Lagu'),
          (true, 'MV'),
        ],
        value: audio.videoMode,
        onChanged: notifier.setVideoMode,
      ),
    );
  }

  Widget _glassTopPillButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return SonaraPressable(
      onTap: onTap,
      pressScale: 0.92,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: alphaColor(Colors.white, 0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: alphaColor(Colors.white, 0.18),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 14),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalRightColumn(
    BuildContext context,
    AudioState audio,
    SonaraSettings settings,
    Color accent,
  ) {
    final notifier = ref.read(audioEngineProvider.notifier);
    final activeTab = _ambientPomodoro ? 'fokus' : _rightPaneMode;

    return Column(
      children: [
        // Top Segmented Switcher: Lirik | Berikutnya + AA
        Row(
          children: [
            Expanded(
              child: SonaraSegmented<String>(
                height: 34,
                onDark: true,
                segments: const [
                  ('lirik', 'Lirik'),
                  ('antrean', 'Berikutnya'),
                ],
                value: activeTab == 'antrean' ? 'antrean' : 'lirik',
                onChanged: (v) => setState(() {
                  _ambientPomodoro = false;
                  _rightPaneMode = v;
                }),
              ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: 'Ukuran teks lirik',
              child: SonaraPressable(
                onTap: notifier.cycleLyricsSize,
                pressScale: 0.9,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: alphaColor(Colors.white, 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text(
                      'AA',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Body: Pomodoro Focus OR Up-Next Queue OR Auto-Scrolling Synced Lyrics
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _ambientPomodoro
                ? KeyedSubtree(
                    key: const ValueKey('r_pomo'),
                    child: _buildAmbientPomodoroView(accent),
                  )
                : (_rightPaneMode == 'antrean'
                    ? KeyedSubtree(
                        key: const ValueKey('r_queue'),
                        child: ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: audio.queue.length,
                          itemBuilder: (_, i) {
                            final t = audio.queue[i];
                            final active = audio.currentTrack?.id == t.id;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              decoration: BoxDecoration(
                                color: active
                                    ? alphaColor(Colors.white, 0.14)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 0,
                                ),
                                onTap: () => notifier.playTrack(t),
                                leading: SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: SonaraArtworkBox(
                                    artworkUrl: t.artworkUrl,
                                    accentHex: t.accentHex,
                                    borderRadius: 8,
                                    iconSize: 16,
                                  ),
                                ),
                                title: Text(
                                  t.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: active
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    fontSize: 13,
                                  ),
                                ),
                                subtitle: Text(
                                  t.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 11,
                                  ),
                                ),
                                trailing: active
                                    ? SonaraMiniEqBars(
                                        isPlaying: audio.isPlaying,
                                        color: Colors.white,
                                        size: 13,
                                      )
                                    : null,
                              ),
                            );
                          },
                        ),
                      )
                    : KeyedSubtree(
                        key: const ValueKey('r_lyrics'),
                        child: _buildLyricsView(
                          audio,
                          settings,
                          accent,
                          frostedPills: true,
                        ),
                      )),
          ),
        ),
        const SizedBox(height: 6),

        // Bottom Minimal Utility Dock
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Pomodoro Fokus',
                icon: Icon(
                  Icons.timer_outlined,
                  size: 19,
                  color: _ambientPomodoro ? Colors.white : Colors.white70,
                ),
                onPressed: () =>
                    setState(() => _ambientPomodoro = !_ambientPomodoro),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Bentuk Suara & EQ',
                icon: const Icon(
                  Icons.headphones_rounded,
                  size: 19,
                  color: Colors.white70,
                ),
                onPressed: () => showSoundShapeModal(context),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Lompat ke Reff',
                icon: const Icon(
                  Icons.bolt_rounded,
                  size: 19,
                  color: Colors.white70,
                ),
                onPressed: notifier.jumpToReff,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Antrean Penuh',
                icon: const Icon(
                  Icons.queue_music_rounded,
                  size: 19,
                  color: Colors.white70,
                ),
                onPressed: () => _showQueueSheet(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLyricsView(
    AudioState audio,
    SonaraSettings settings,
    Color accent, {
    bool frostedPills = false,
  }) {
    return _SyncedLyricsList(
      audio: audio,
      settings: settings,
      frostedPills: frostedPills,
    );
  }

  Widget _buildAmbientPomodoroView(Color accent) {
    final mins = (_pomodoroSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_pomodoroSeconds % 60).toString().padLeft(2, '0');
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$mins:$secs',
              style: const TextStyle(
                fontSize: 52,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.5,
                color: Colors.white,
                fontFeatures: SonaraType.tabular,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _pomoRunning ? 'Sesi fokus berjalan' : 'Timer Fokus Pomodoro',
              style: TextStyle(
                color: alphaColor(Colors.white, 0.68),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF101218),
                  ),
                  onPressed: _togglePomodoro,
                  icon: Icon(
                    _pomoRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  label: Text(_pomoRunning ? 'Jeda' : 'Mulai 25m'),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: alphaColor(Colors.white, 0.28)),
                  ),
                  onPressed: () {
                    _pomoTimer?.cancel();
                    setState(() {
                      _pomoRunning = false;
                      _pomodoroSeconds = 25 * 60;
                    });
                  },
                  child: const Text('Reset'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncedLyricsList extends ConsumerStatefulWidget {
  final AudioState audio;
  final SonaraSettings settings;
  final bool frostedPills;

  const _SyncedLyricsList({
    required this.audio,
    required this.settings,
    required this.frostedPills,
  });

  @override
  ConsumerState<_SyncedLyricsList> createState() => _SyncedLyricsListState();
}

class _SyncedLyricsListState extends ConsumerState<_SyncedLyricsList> {
  final ScrollController _scroll = ScrollController();
  int _lastScrolledIdx = -1;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audio = widget.audio;
    final settings = widget.settings;

    if (audio.loadingLyrics) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    if (audio.lyrics.isEmpty) {
      return Center(
        child: Text(
          'Lirik belum tersedia untuk lagu ini',
          style: TextStyle(
            color: alphaColor(Colors.white, 0.65),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    int activeIdx = 0;
    final adjustedPos =
        audio.position + Duration(milliseconds: audio.lyricsOffsetMs);
    for (int i = 0; i < audio.lyrics.length; i++) {
      if (adjustedPos >= audio.lyrics[i].timestamp) {
        activeIdx = i;
      }
    }

    if (settings.lyricsFollowPlayback &&
        activeIdx != _lastScrolledIdx &&
        _scroll.hasClients &&
        _scroll.positions.length == 1) {
      _lastScrolledIdx = activeIdx;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients || _scroll.positions.length != 1) {
          return;
        }
        final target = math.max(0.0, (activeIdx * 54.0) - 80.0);
        _scroll.animateTo(
          target.clamp(0.0, _scroll.position.maxScrollExtent),
          duration: const Duration(milliseconds: 340),
          curve: SonaraMotion.smoothOut,
        );
      });
    }

    final sizeScale = [0.88, 1.0, 1.16][audio.lyricsSizeIndex.clamp(0, 2)];
    final gap = settings.lyricsDensity == 'rapat'
        ? 6.0
        : (settings.lyricsDensity == 'lega' ? 14.0 : 10.0);

    return Column(
      children: [
        if (audio.lyricsSource.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: alphaColor(Colors.white, 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    audio.lyricsSource,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => ref
                      .read(audioEngineProvider.notifier)
                      .setLyricsOffsetMs(audio.lyricsOffsetMs - 500),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      '-0.5d',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: SonaraType.tabular,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => ref
                      .read(audioEngineProvider.notifier)
                      .setLyricsOffsetMs(audio.lyricsOffsetMs + 500),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      '+0.5d',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: SonaraType.tabular,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.separated(
            controller: _scroll,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: audio.lyrics.length,
            separatorBuilder: (_, __) => SizedBox(height: gap),
            itemBuilder: (_, idx) {
              final line = audio.lyrics[idx];
              final isActive = idx == activeIdx;
              final align = settings.dualSideDuet && line.isSecondSinger
                  ? TextAlign.right
                  : (settings.lyricsAlign == 'tengah'
                      ? TextAlign.center
                      : settings.lyricsAlign == 'kanan'
                          ? TextAlign.right
                          : TextAlign.left);

              final usePill =
                  widget.frostedPills || settings.lyricsStyle == 'chat';
              final baseStyle = TextStyle(
                fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                fontSize: (isActive ? 19.5 : 15.0) * sizeScale,
                height: 1.28,
                letterSpacing: isActive ? -0.3 : -0.1,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                color: isActive
                    ? Colors.white
                    : (settings.dimOtherLines
                        ? alphaColor(Colors.white, 0.38)
                        : alphaColor(Colors.white, 0.72)),
              );

              Widget textWidget;
              if (isActive && line.words.isNotEmpty) {
                textWidget = RichText(
                  textAlign: align,
                  text: TextSpan(
                    style: baseStyle,
                    children: List.generate(line.words.length, (wi) {
                      final w = line.words[wi];
                      final sung = adjustedPos >= w.timestamp;
                      return TextSpan(
                        text: wi == line.words.length - 1
                            ? w.text
                            : '${w.text} ',
                        style: TextStyle(
                          color: sung
                              ? Colors.white
                              : alphaColor(Colors.white, 0.48),
                        ),
                      );
                    }),
                  ),
                );
              } else {
                textWidget = AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 240),
                  curve: SonaraMotion.smoothOut,
                  style: baseStyle,
                  child: Text(line.text, textAlign: align),
                );
              }

              if (line.translation != null && line.translation!.isNotEmpty) {
                textWidget = Column(
                  crossAxisAlignment: align == TextAlign.right
                      ? CrossAxisAlignment.end
                      : (align == TextAlign.center
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start),
                  children: [
                    textWidget,
                    const SizedBox(height: 3),
                    Text(
                      line.translation!,
                      textAlign: align,
                      style: TextStyle(
                        fontSize: (isActive ? 13.0 : 11.5) * sizeScale,
                        fontWeight: FontWeight.w500,
                        color: alphaColor(
                          Colors.white,
                          isActive ? 0.76 : 0.36,
                        ),
                      ),
                    ),
                  ],
                );
              }

              if (!isActive &&
                  settings.lyricsLineBlur &&
                  settings.glassBlur) {
                textWidget = ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 0.9, sigmaY: 0.9),
                  child: textWidget,
                );
              }

              return GestureDetector(
                onTap: settings.lyricsTapToSeek
                    ? () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(audioEngineProvider.notifier)
                            .seek(line.timestamp);
                      }
                    : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: SonaraMotion.smoothOut,
                  padding: usePill
                      ? const EdgeInsets.symmetric(horizontal: 13, vertical: 9)
                      : const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  decoration: usePill
                      ? BoxDecoration(
                          color: isActive
                              ? alphaColor(Colors.white, 0.20)
                              : alphaColor(Colors.white, 0.06),
                          borderRadius: BorderRadius.circular(15),
                          border: isActive
                              ? Border.all(
                                  color: alphaColor(Colors.white, 0.22),
                                  width: 0.8,
                                )
                              : null,
                        )
                      : null,
                  child: textWidget,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

void showSoundShapeModal(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _SoundShapeSheet(),
  );
}

class _SoundShapeSheet extends ConsumerWidget {
  const _SoundShapeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder: (_, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Theme.of(context).dividerColor,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bentuk Suara & Equalizer',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              FilterChip(
                label: const Text('Asli (A/B)'),
                selected: audio.bypassOriginal,
                onSelected: (v) =>
                    notifier.updateSoundControls(bypassOriginal: v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: soundPresets
                .map(
                  (p) => ChoiceChip(
                    label: Text(p),
                    selected: audio.soundPreset == p,
                    onSelected: (_) => notifier.selectPreset(p),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Pad 2D (Hangat / Terang · Dekat / Lapang)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              return GestureDetector(
                onPanUpdate: (d) {
                  final nx =
                      ((d.localPosition.dx / box.maxWidth) * 2 - 1).clamp(
                    -1.0,
                    1.0,
                  );
                  final ny = ((d.localPosition.dy / 160.0) * 2 - 1).clamp(
                    -1.0,
                    1.0,
                  );
                  notifier.updateSoundControls(
                    padWarmBright: nx,
                    padNearWide: ny,
                  );
                },
                child: Container(
                  height: 160,
                  decoration: BoxDecoration(
                    color: alphaColor(scheme.primary, 0.10),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: alphaColor(scheme.primary, 0.45)),
                  ),
                  child: Stack(
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.all(10),
                          child: Text('Hangat'),
                        ),
                      ),
                      const Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: EdgeInsets.all(10),
                          child: Text('Terang'),
                        ),
                      ),
                      const Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: EdgeInsets.all(8),
                          child: Text('Lapang'),
                        ),
                      ),
                      const Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.all(8),
                          child: Text('Dekat'),
                        ),
                      ),
                      Align(
                        alignment: Alignment(
                          audio.padWarmBright,
                          audio.padNearWide,
                        ),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: alphaColor(scheme.primary, 0.45),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          _sliderRow(
            context,
            'Bass (${audio.bassDb.toStringAsFixed(1)} dB)',
            audio.bassDb,
            -6,
            6,
            (v) => notifier.updateSoundControls(bassDb: v),
          ),
          _sliderRow(
            context,
            'Ruang / Gema (${(audio.roomReverb * 100).round()}%)',
            audio.roomReverb,
            0,
            1,
            (v) => notifier.updateSoundControls(roomReverb: v),
          ),
          _sliderRow(
            context,
            'Kecepatan Putar (${audio.speedRate.toStringAsFixed(2)}x)',
            audio.speedRate,
            0.5,
            2.0,
            (v) => notifier.updateSoundControls(speedRate: v),
          ),
          Wrap(
            spacing: 6,
            children: [0.75, 1.0, 1.25, 1.5, 2.0].map((sp) {
              final active = (audio.speedRate - sp).abs() < 0.02;
              return ChoiceChip(
                label: Text('${sp}x'),
                selected: active,
                onSelected: (_) => notifier.updateSoundControls(speedRate: sp),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text(
            'AutoEQ Profil Perangkat',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children:
                ['Datar', 'TWS', 'IEM', 'Over-Ear', 'Speaker'].map((prof) {
              return ChoiceChip(
                label: Text(prof),
                selected: audio.autoEqProfile == prof,
                onSelected: (_) =>
                    notifier.updateSoundControls(autoEqProfile: prof),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          _sliderRow(
            context,
            'Preamp (${audio.preampDb >= 0 ? "+" : ""}${audio.preampDb.toStringAsFixed(1)} dB)',
            audio.preampDb,
            -6,
            6,
            (v) => notifier.updateSoundControls(preampDb: v),
          ),
          _sliderRow(
            context,
            'Level Vokal (${(audio.vocalLevel * 100).round()}%)',
            audio.vocalLevel,
            0.15,
            1.0,
            (v) => notifier.updateSoundControls(vocalLevel: v),
          ),
          const SizedBox(height: 12),
          Text(
            'Equalizer 10-Band (31 Hz - 16 kHz)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 124,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(audio.eqBands.length, (i) {
                const labels = [
                  '31',
                  '62',
                  '125',
                  '250',
                  '500',
                  '1k',
                  '2k',
                  '4k',
                  '8k',
                  '16k',
                ];
                return Column(
                  children: [
                    Expanded(
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: Slider(
                          value: audio.eqBands[i].clamp(-6.0, 6.0),
                          min: -6,
                          max: 6,
                          onChanged: (v) {
                            final next = List<double>.from(audio.eqBands);
                            next[i] = v;
                            notifier.updateSoundControls(eqBands: next);
                          },
                        ),
                      ),
                    ),
                    Text(
                      labels[i],
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontFeatures: SonaraType.tabular,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sliderRow(
    BuildContext context,
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(fontFeatures: SonaraType.tabular),
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
