import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/desktop/desktop_experience.dart' show SonaraArtworkBox;
import '../services/audio_engine_service.dart';
import '../theme/settings_provider.dart';
import '../theme/sonara_motion.dart';
import '../theme/sonara_tokens.dart';

/// Live interactive Dynamic Island widget supporting both Capsule and Expanded
/// Card states, honoring all 6 Auvalys Dynamic Island customization sub-menus:
/// - Gaya & Siap Pakai (5 presets + 8 surface styles)
/// - Warna dan cahaya (rim light, EQ color mode, glow %)
/// - Kapsul (cover, text mode: tanpa/judul/lirik, EQ + 3 shapes, width/height)
/// - Kartu (kartu/baris layout, radius mode, artist, lyrics, time, play, like,
///   volume slider, icon style: isi/garis)
/// - Sampul (kotak/bulat/piringan + smooth spinning animation)
/// - Letak, ukuran & Sentuhan (tap action, swipe to skip, haptic feedback)
class SonaraDynamicIslandLive extends ConsumerStatefulWidget {
  final VoidCallback onOpenPlayer;

  const SonaraDynamicIslandLive({
    super.key,
    required this.onOpenPlayer,
  });

  @override
  ConsumerState<SonaraDynamicIslandLive> createState() =>
      _SonaraDynamicIslandLiveState();
}

class _SonaraDynamicIslandLiveState
    extends ConsumerState<SonaraDynamicIslandLive>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  double _swipeDragDx = 0;
  late final AnimationController _spinCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  void _syncSpin({required bool shouldSpin}) {
    if (shouldSpin) {
      if (!_spinCtrl.isAnimating) {
        _spinCtrl.repeat();
      }
    } else {
      if (_spinCtrl.isAnimating) {
        _spinCtrl.stop();
      }
    }
  }

  String _formatDur(Duration d) {
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _formatRem(Duration pos, Duration dur) {
    final rem = dur - pos;
    if (rem.isNegative) {
      return '-0:00';
    }
    return '-${_formatDur(rem)}';
  }

  String _activeLyricText(AudioState audio) {
    if (audio.lyrics.isEmpty) {
      return '';
    }
    final adjusted =
        audio.position + Duration(milliseconds: audio.lyricsOffsetMs);
    String current = audio.lyrics.first.text;
    for (final line in audio.lyrics) {
      if (adjusted >= line.timestamp) {
        current = line.text;
      }
    }
    return current;
  }

  void _haptic(SonaraSettings s) {
    if (s.diHapticOnTouch) {
      HapticFeedback.selectionClick();
    }
  }

  double _resolvedCardRadius(SonaraSettings s, double capRadius) {
    switch (s.diCardRadiusMode) {
      case 'kecil':
        return 14.0;
      case 'sedang':
        return 22.0;
      case 'besar':
        return 30.0;
      case 'ikut_kapsul':
      default:
        return capRadius >= 40 ? 28.0 : capRadius.clamp(12.0, 28.0);
    }
  }

  BoxDecoration _surfaceDecoration({
    required BuildContext context,
    required SonaraSettings settings,
    required Color trackAccent,
    required double radius,
    required bool isLight,
    required Color fg,
  }) {
    final style = settings.diSurfaceStyle;
    final scheme = Theme.of(context).colorScheme;
    final accent =
        style == 'sampul' || style == 'gradasi' ? trackAccent : scheme.primary;
    final glowRatio = (settings.diGlowPercent / 100.0).clamp(0.0, 1.0);

    Color? bg;
    Gradient? gradient;

    switch (style) {
      case 'putih':
        bg = const Color(0xF5FFFFFF);
        break;
      case 'otomatis':
        bg = isLight ? const Color(0xF2FFFFFF) : const Color(0xF011131B);
        break;
      case 'kaca':
        bg = isLight
            ? alphaColor(Colors.white, 0.78)
            : alphaColor(const Color(0xFF171B27), 0.72);
        break;
      case 'buram':
        bg = isLight
            ? alphaColor(const Color(0xFFF3F5FA), 0.80)
            : alphaColor(const Color(0xFF1B1F2D), 0.74);
        break;
      case 'bening':
        bg = isLight
            ? alphaColor(Colors.white, 0.56)
            : alphaColor(const Color(0xFF10131C), 0.54);
        break;
      case 'sampul':
        bg = Color.alphaBlend(
          alphaColor(trackAccent, 0.45),
          const Color(0xEE12141E),
        );
        break;
      case 'gradasi':
        gradient = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              alphaColor(trackAccent, 0.78),
              const Color(0xFF171A26),
            ),
            const Color(0xF212141D),
          ],
        );
        break;
      case 'hitam':
      default:
        bg = const Color(0xF50B0C10);
        break;
    }

    return BoxDecoration(
      color: bg,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: settings.diRimLight
          ? Border.all(
              color: alphaColor(accent, 0.78),
              width: 1.4,
            )
          : Border.all(
              color: alphaColor(fg, isLight ? 0.14 : 0.16),
              width: 0.9,
            ),
      boxShadow: [
        BoxShadow(
          color: alphaColor(Colors.black, 0.30),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
        if (glowRatio > 0.04)
          BoxShadow(
            color: alphaColor(accent, glowRatio * 0.42),
            blurRadius: 12 + glowRatio * 20,
            spreadRadius: glowRatio * 1.5,
          ),
      ],
    );
  }

  Widget _buildCoverArt({
    required SonaraTrack track,
    required SonaraSettings settings,
    required double size,
    required bool reduce,
  }) {
    final isVinyl = settings.diCoverShape == 'piringan';
    final isCircle = settings.diCoverShape == 'bulat' || isVinyl;
    final radius = isCircle ? 999.0 : (size * 0.24).clamp(5.0, 12.0);

    Widget art = SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SonaraArtworkBox(
            artworkUrl: track.artworkUrl,
            accentHex: track.accentHex,
            borderRadius: radius,
            iconSize: size * 0.52,
          ),
          if (isVinyl)
            Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                color: const Color(0xFF101218),
                shape: BoxShape.circle,
                border: Border.all(
                  color: alphaColor(Colors.white, 0.45),
                  width: 1.1,
                ),
              ),
            ),
        ],
      ),
    );

    if (settings.diCoverSpin && !reduce) {
      art = RotationTransition(turns: _spinCtrl, child: art);
    }
    return art;
  }

  Widget _buildEqIndicator({
    required SonaraSettings settings,
    required bool isPlaying,
    required Color color,
  }) {
    switch (settings.diEqShape) {
      case 'titik':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            3,
            (i) => Container(
              width: 4.5,
              height: 4.5,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: alphaColor(color, isPlaying ? 0.95 : 0.45),
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      case 'gelombang':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [5.0, 12.0, 8.0, 14.0, 6.0].map((h) {
            return Container(
              width: 2.2,
              height: isPlaying ? h : h * 0.55,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(99),
              ),
            );
          }).toList(),
        );
      case 'batang':
      default:
        return SonaraMiniEqBars(
          isPlaying: isPlaying,
          color: color,
          size: 14,
        );
    }
  }

  void _handleCapsuleTap(SonaraSettings settings, AudioEngineNotifier notifier) {
    _haptic(settings);
    switch (settings.diTapAction) {
      case 'putar_jeda':
        notifier.togglePlayPause();
        break;
      case 'buka_app':
        widget.onOpenPlayer();
        break;
      case 'buka_kartu':
      default:
        setState(() => _expanded = !_expanded);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sonaraSettingsProvider);
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final track = audio.currentTrack;
    if (track == null) {
      return const SizedBox.shrink();
    }

    final reduce = MediaQuery.maybeDisableAnimationsOf(context) == true;
    _syncSpin(
      shouldSpin: settings.diCoverSpin && audio.isPlaying && !reduce,
    );

    final systemDark = Theme.of(context).brightness == Brightness.dark;
    final style = settings.diSurfaceStyle;
    final isLight = style == 'putih' ||
        (style == 'otomatis' && !systemDark) ||
        (style == 'kaca' && !systemDark && settings.dynamicIslandPreset == 'Siang') ||
        (style != 'hitam' &&
            style != 'sampul' &&
            style != 'gradasi' &&
            (settings.dynamicIslandPreset == 'Siang' ||
                settings.dynamicIslandPreset == 'Embun'));

    final fg = isLight ? const Color(0xFF14161D) : Colors.white;
    final sub = isLight
        ? alphaColor(const Color(0xFF14161D), 0.64)
        : alphaColor(Colors.white, 0.68);
    final trackAccent = Color(track.accentHex);
    final scheme = Theme.of(context).colorScheme;
    final eqColor = settings.diEqColorMode == 'aksen' ? scheme.primary : fg;

    final usesGlass = settings.glassBlur &&
        (style == 'kaca' || style == 'buram' || style == 'bening');
    final sigma = usesGlass ? (style == 'bening' ? 14.0 : 24.0) : 0.0;

    final capRadius = settings.diRadiusDp >= 22 ? 999.0 : settings.diRadiusDp;
    final cardRadius = _resolvedCardRadius(settings, capRadius);
    final maxViewportW = math.max(240.0, MediaQuery.of(context).size.width - 24);
    final capWidth = (settings.diCapsuleWidthDp.clamp(170.0, math.min(340.0, maxViewportW))).toDouble();
    final capHeight = settings.diCapsuleHeightDp.clamp(34.0, 54.0);
    final cardWidth = math.min(352.0, maxViewportW);

    final activeLyric = _activeLyricText(audio);
    final isFav = audio.isFavorite(track.id);
    final progress = audio.duration.inMilliseconds > 0
        ? (audio.position.inMilliseconds / audio.duration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;
    final filledIcons = settings.diCardIconStyle != 'garis';

    final content = _expanded
        ? _buildExpandedCard(
            context: context,
            track: track,
            audio: audio,
            notifier: notifier,
            settings: settings,
            fg: fg,
            sub: sub,
            eqColor: eqColor,
            activeLyric: activeLyric,
            isFav: isFav,
            progress: progress,
            filledIcons: filledIcons,
            reduce: reduce,
          )
        : _buildCapsuleContent(
            track: track,
            audio: audio,
            notifier: notifier,
            settings: settings,
            fg: fg,
            eqColor: eqColor,
            activeLyric: activeLyric,
            reduce: reduce,
          );

    final radius = _expanded ? cardRadius : capRadius;
    final decoration = _surfaceDecoration(
      context: context,
      settings: settings,
      trackAccent: trackAccent,
      radius: radius,
      isLight: isLight,
      fg: fg,
    );

    Widget island = AnimatedContainer(
      duration: Duration(milliseconds: reduce ? 0 : 280),
      curve: SonaraMotion.spring,
      width: _expanded ? cardWidth : capWidth,
      constraints: BoxConstraints(
        minHeight: _expanded ? 116 : capHeight,
      ),
      padding: _expanded
          ? const EdgeInsets.fromLTRB(16, 14, 16, 14)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: decoration,
      child: content,
    );

    if (sigma > 0) {
      island = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: island,
        ),
      );
    }

    return GestureDetector(
      onHorizontalDragUpdate: settings.diSwipeTrack
          ? (d) => _swipeDragDx += d.delta.dx
          : null,
      onHorizontalDragEnd: settings.diSwipeTrack
          ? (_) {
              if (_swipeDragDx <= -36) {
                _haptic(settings);
                notifier.playNext();
              } else if (_swipeDragDx >= 36) {
                _haptic(settings);
                notifier.playPrevious();
              }
              _swipeDragDx = 0;
            }
          : null,
      onHorizontalDragCancel: () => _swipeDragDx = 0,
      onTap: _expanded ? null : () => _handleCapsuleTap(settings, notifier),
      child: island,
    );
  }

  Widget _buildCapsuleContent({
    required SonaraTrack track,
    required AudioState audio,
    required AudioEngineNotifier notifier,
    required SonaraSettings settings,
    required Color fg,
    required Color eqColor,
    required String activeLyric,
    required bool reduce,
  }) {
    final textMode = settings.diCapsuleTextMode;
    final displayText = textMode == 'tanpa'
        ? ''
        : (textMode == 'lirik' && activeLyric.isNotEmpty
            ? activeLyric
            : track.title);

    return Row(
      mainAxisSize: MainAxisSize.max,
      children: [
        if (settings.diShowCover) ...[
          _buildCoverArt(
            track: track,
            settings: settings,
            size: 24,
            reduce: reduce,
          ),
          const SizedBox(width: 8),
        ],
        if (textMode != 'tanpa')
          Expanded(
            child: Text(
              displayText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else
          const Spacer(),
        if (settings.diShowEq) ...[
          const SizedBox(width: 8),
          _buildEqIndicator(
            settings: settings,
            isPlaying: audio.isPlaying,
            color: eqColor,
          ),
        ],
        const SizedBox(width: 6),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _haptic(settings);
            notifier.togglePlayPause();
          },
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Icon(
              audio.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 18,
              color: fg,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExpandedCard({
    required BuildContext context,
    required SonaraTrack track,
    required AudioState audio,
    required AudioEngineNotifier notifier,
    required SonaraSettings settings,
    required Color fg,
    required Color sub,
    required Color eqColor,
    required String activeLyric,
    required bool isFav,
    required double progress,
    required bool filledIcons,
    required bool reduce,
  }) {
    final isRowLayout = settings.diCardLayout == 'baris';
    final playIcon = audio.isPlaying
        ? (filledIcons ? Icons.pause_rounded : Icons.pause_circle_outline_rounded)
        : (filledIcons
            ? Icons.play_arrow_rounded
            : Icons.play_circle_outline_rounded);

    if (isRowLayout) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  _haptic(settings);
                  setState(() => _expanded = false);
                  widget.onOpenPlayer();
                },
                child: _buildCoverArt(
                  track: track,
                  settings: settings,
                  size: 46,
                  reduce: reduce,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    _haptic(settings);
                    setState(() => _expanded = false);
                    widget.onOpenPlayer();
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (settings.diCardShowArtist)
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: sub, fontSize: 11.5),
                        ),
                    ],
                  ),
                ),
              ),
              if (settings.diCardShowLikeBtn)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    _haptic(settings);
                    notifier.toggleFavorite(track.id);
                  },
                  icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 19,
                    color: isFav ? Theme.of(context).colorScheme.primary : sub,
                  ),
                ),
              if (settings.diCardShowPlayBtn)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    _haptic(settings);
                    notifier.togglePlayPause();
                  },
                  icon: Icon(playIcon, size: 24, color: fg),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Lipat kapsul',
                onPressed: () {
                  _haptic(settings);
                  setState(() => _expanded = false);
                },
                icon: Icon(Icons.keyboard_arrow_up_rounded, size: 20, color: sub),
              ),
            ],
          ),
          if (settings.diCardShowLyrics && activeLyric.isNotEmpty) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                activeLyric,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: alphaColor(fg, 0.85),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (settings.diCardShowVolume) ...[
            const SizedBox(height: 4),
            _buildCompactVolumeRow(audio, notifier, fg, sub),
          ],
        ],
      );
    }

    // Standard full 'kartu' layout
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () {
                _haptic(settings);
                setState(() => _expanded = false);
                widget.onOpenPlayer();
              },
              child: _buildCoverArt(
                track: track,
                settings: settings,
                size: 52,
                reduce: reduce,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  _haptic(settings);
                  setState(() => _expanded = false);
                  widget.onOpenPlayer();
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (settings.diCardShowArtist)
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: sub,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (settings.diShowEq) ...[
              _buildEqIndicator(
                settings: settings,
                isPlaying: audio.isPlaying,
                color: eqColor,
              ),
              const SizedBox(width: 4),
            ],
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Lipat kapsul',
              onPressed: () {
                _haptic(settings);
                setState(() => _expanded = false);
              },
              icon: Icon(Icons.keyboard_arrow_up_rounded, size: 20, color: sub),
            ),
          ],
        ),
        if (settings.diCardShowLyrics && activeLyric.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            activeLyric,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: alphaColor(fg, 0.88),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ],
        if (settings.diCardShowTime) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: alphaColor(fg, 0.16),
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDur(audio.position),
                style: TextStyle(
                  color: sub,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                _formatRem(audio.position, audio.duration),
                style: TextStyle(
                  color: sub,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
        if (settings.diCardShowPlayBtn || settings.diCardShowLikeBtn) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (settings.diCardShowLikeBtn)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Sukai lagu',
                  onPressed: () {
                    _haptic(settings);
                    notifier.toggleFavorite(track.id);
                  },
                  icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 20,
                    color: isFav ? Theme.of(context).colorScheme.primary : sub,
                  ),
                )
              else
                const SizedBox(width: 36),
              if (settings.diCardShowPlayBtn)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        _haptic(settings);
                        notifier.playPrevious();
                      },
                      icon: Icon(
                        Icons.fast_rewind_rounded,
                        size: 24,
                        color: fg,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        _haptic(settings);
                        notifier.togglePlayPause();
                      },
                      icon: Icon(playIcon, size: 30, color: fg),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        _haptic(settings);
                        notifier.playNext();
                      },
                      icon: Icon(
                        Icons.fast_forward_rounded,
                        size: 24,
                        color: fg,
                      ),
                    ),
                  ],
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Buka pemutar penuh',
                onPressed: () {
                  _haptic(settings);
                  setState(() => _expanded = false);
                  widget.onOpenPlayer();
                },
                icon: Icon(Icons.open_in_full_rounded, size: 17, color: sub),
              ),
            ],
          ),
        ],
        if (settings.diCardShowVolume) ...[
          const SizedBox(height: 2),
          _buildCompactVolumeRow(audio, notifier, fg, sub),
        ],
      ],
    );
  }

  Widget _buildCompactVolumeRow(
    AudioState audio,
    AudioEngineNotifier notifier,
    Color fg,
    Color sub,
  ) {
    return Row(
      children: [
        Icon(Icons.volume_mute_rounded, size: 15, color: sub),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: SliderComponentShape.noThumb,
              overlayShape: SliderComponentShape.noOverlay,
            ),
            child: Slider(
              value: audio.volume,
              activeColor: fg,
              inactiveColor: alphaColor(fg, 0.20),
              onChanged: notifier.setVolume,
            ),
          ),
        ),
        Icon(Icons.volume_up_rounded, size: 15, color: sub),
      ],
    );
  }
}
