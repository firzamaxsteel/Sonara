import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/audio_engine_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../desktop/desktop_experience.dart' show SonaraArtworkBox;

/// Multi-plane 3D spatial backdrop inspired by Auvalys & Apple Music iOS 27.
/// Combines blurred album depth layers, 3D perspective aurora ribbons, and
/// volumetric light spheres that drift organically with playback.
class Sonara3dPlayerBackdrop extends StatefulWidget {
  final SonaraTrack? track;
  final bool isPlaying;
  final SonaraSettings settings;
  final Color accent;

  const Sonara3dPlayerBackdrop({
    super.key,
    required this.track,
    required this.isPlaying,
    required this.settings,
    required this.accent,
  });

  @override
  State<Sonara3dPlayerBackdrop> createState() => _Sonara3dPlayerBackdropState();
}

class _Sonara3dPlayerBackdropState extends State<Sonara3dPlayerBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
    _syncAnimation();
  }

  bool get _shouldAnimate =>
      widget.isPlaying &&
      widget.settings.animatedCover &&
      widget.settings.smoothAnimations &&
      widget.settings.screenMotionMode != 'statis' &&
      widget.settings.playerBgStyle != 'warna_polos';

  void _syncAnimation() {
    if (_shouldAnimate) {
      if (!_ctrl.isAnimating) _ctrl.repeat();
    } else {
      if (_ctrl.isAnimating) _ctrl.stop();
    }
  }

  @override
  void didUpdateWidget(covariant Sonara3dPlayerBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  (Color, Color, Color) _harmonicTriad(Color base) {
    final hsl = HSLColor.fromColor(base);
    final sat = hsl.saturation.clamp(0.48, 0.88);
    final primary = hsl
        .withSaturation(sat)
        .withLightness(hsl.lightness.clamp(0.42, 0.62))
        .toColor();
    final warmShift = hsl
        .withHue((hsl.hue + 38) % 360)
        .withSaturation((sat * 0.92).clamp(0.38, 0.85))
        .withLightness(0.50)
        .toColor();
    final deepShift = hsl
        .withHue((hsl.hue + 318) % 360)
        .withSaturation((sat * 0.85).clamp(0.35, 0.80))
        .withLightness(0.28)
        .toColor();
    return (primary, warmShift, deepShift);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) == true;
    if (reduce && _ctrl.isAnimating) {
      _ctrl.stop();
    }

    if (widget.settings.playerBgStyle == 'warna_polos') {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(
                alphaColor(widget.accent, 0.14),
                const Color(0xFF0E1118),
              ),
              const Color(0xFF080A0F),
            ],
          ),
        ),
      );
    }

    final (c1, c2, c3) = _harmonicTriad(widget.accent);
    final art = widget.track?.artworkUrl;
    final isNight = widget.settings.screenMotionMode == 'layar_malam';
    final use3d = widget.settings.player3dMotion;

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: c1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, animatedPrimary, _) {
        final primary = animatedPrimary ?? c1;
        return AnimatedBuilder(
          animation: _ctrl,
          builder: (context, child) {
            final phase = reduce ? 0.18 : _ctrl.value * math.pi * 2;
            final tiltX = use3d ? math.sin(phase) * 0.08 : 0.0;
            final tiltY = use3d ? math.cos(phase * 0.7) * 0.08 : 0.0;

            return Stack(
              fit: StackFit.expand,
              children: [
                // Deep spatial base canvas
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.alphaBlend(
                          alphaColor(primary, 0.42),
                          const Color(0xFF0D1018),
                        ),
                        Color.alphaBlend(
                          alphaColor(c3, 0.48),
                          const Color(0xFF080A10),
                        ),
                        const Color(0xFF06070C),
                      ],
                    ),
                  ),
                ),

                // Far blurred album art depth plane with 3D perspective drift
                if (art != null && art.isNotEmpty)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateX(tiltX)
                      ..rotateY(tiltY)
                      ..scaleByDouble(
                        1.18 + (use3d ? 0.04 * math.sin(phase) : 0.0),
                        1.18 + (use3d ? 0.04 * math.sin(phase) : 0.0),
                        1.0,
                        1.0,
                      ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 650),
                      child: ImageFiltered(
                        key: ValueKey('bg_art_$art'),
                        imageFilter: ImageFilter.blur(
                          sigmaX: widget.settings.glassBlur ? 44 : 18,
                          sigmaY: widget.settings.glassBlur ? 44 : 18,
                        ),
                        child: Opacity(
                          opacity: isNight ? 0.28 : 0.50,
                          child: Image.network(
                            art,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Auvalys-style 3D volumetric aurora mesh & depth ribbons
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _Spatial3dMeshPainter(
                      phase: phase,
                      primary: primary,
                      secondary: c2,
                      deep: c3,
                      depth3d: use3d,
                      dimFactor: isNight ? 0.55 : 1.0,
                    ),
                  ),
                ),

                // Readability contrast guard (top + bottom soft scrim)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        alphaColor(Colors.black, isNight ? 0.44 : 0.20),
                        alphaColor(Colors.black, isNight ? 0.34 : 0.12),
                        alphaColor(Colors.black, isNight ? 0.72 : 0.52),
                      ],
                      stops: const [0.0, 0.44, 1.0],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Spatial3dMeshPainter extends CustomPainter {
  final double phase;
  final Color primary;
  final Color secondary;
  final Color deep;
  final bool depth3d;
  final double dimFactor;

  const _Spatial3dMeshPainter({
    required this.phase,
    required this.primary,
    required this.secondary,
    required this.deep,
    required this.depth3d,
    required this.dimFactor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shortest = math.min(w, h);

    // 1. Three orbital 3D volumetric spheres (near, mid, far Z-planes)
    final orbs = [
      (
        cx: w * (0.24 + 0.18 * math.cos(phase)),
        cy: h * (0.26 + 0.12 * math.sin(phase * 1.2)),
        r: shortest * (0.62 + 0.08 * math.sin(phase)),
        color: primary,
        alpha: 0.44 * dimFactor,
      ),
      (
        cx: w * (0.78 + 0.16 * math.sin(phase * 0.8 + 1.4)),
        cy: h * (0.36 + 0.15 * math.cos(phase)),
        r: shortest * (0.56 + 0.07 * math.cos(phase * 1.3)),
        color: secondary,
        alpha: 0.36 * dimFactor,
      ),
      (
        cx: w * (0.46 + 0.20 * math.sin(phase + 2.6)),
        cy: h * (0.76 + 0.10 * math.cos(phase * 0.9)),
        r: shortest * 0.68,
        color: deep,
        alpha: 0.48 * dimFactor,
      ),
    ];

    for (final o in orbs) {
      final rect = Rect.fromCircle(center: Offset(o.cx, o.cy), radius: o.r);
      final paint = Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(
          colors: [
            alphaColor(o.color, o.alpha.clamp(0.0, 1.0)),
            alphaColor(o.color, (o.alpha * 0.35).clamp(0.0, 1.0)),
            alphaColor(o.color, 0.0),
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(rect);
      canvas.drawCircle(Offset(o.cx, o.cy), o.r, paint);
    }

    if (!depth3d) return;

    // 2. 3D perspective flowing wave ribbons (Auvalys spatial floor & halo)
    for (int layer = 0; layer < 3; layer++) {
      final depthT = layer / 2.0; // 0 = far, 1 = near
      final baseY = h * (0.50 + depthT * 0.22);
      final amp = h * (0.045 + depthT * 0.025);
      final freq = 1.35 + layer * 0.35;
      final localPhase = phase * (layer.isEven ? 1.0 : -0.85) + layer * 1.3;

      final ribbonPath = Path()..moveTo(0, h);
      ribbonPath.lineTo(0, baseY);
      const steps = 28;
      for (int i = 0; i <= steps; i++) {
        final t = i / steps;
        final x = w * t;
        final perspectivePull = math.sin(t * math.pi);
        final y = baseY +
            math.sin(t * math.pi * freq + localPhase) * amp * perspectivePull +
            math.cos(t * math.pi * 2.2 - localPhase * 0.6) * (amp * 0.42);
        ribbonPath.lineTo(x, y);
      }
      ribbonPath
        ..lineTo(w, h)
        ..close();

      final ribbonColor = layer == 0
          ? secondary
          : (layer == 1 ? primary : deep);
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            alphaColor(ribbonColor, (0.16 - layer * 0.03) * dimFactor),
            alphaColor(ribbonColor, 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, baseY - amp * 2, w, h - baseY + amp * 2));
      canvas.drawPath(ribbonPath, fillPaint);

      // Specular crest line along the 3D wave ridge
      final crestPath = Path();
      for (int i = 0; i <= steps; i++) {
        final t = i / steps;
        final x = w * t;
        final perspectivePull = math.sin(t * math.pi);
        final y = baseY +
            math.sin(t * math.pi * freq + localPhase) * amp * perspectivePull +
            math.cos(t * math.pi * 2.2 - localPhase * 0.6) * (amp * 0.42);
        if (i == 0) {
          crestPath.moveTo(x, y);
        } else {
          crestPath.lineTo(x, y);
        }
      }
      final crestPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..shader = LinearGradient(
          colors: [
            alphaColor(Colors.white, 0.0),
            alphaColor(
              Color.lerp(ribbonColor, Colors.white, 0.55)!,
              (0.22 - layer * 0.04) * dimFactor,
            ),
            alphaColor(Colors.white, 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, baseY - amp, w, amp * 2));
      canvas.drawPath(crestPath, crestPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _Spatial3dMeshPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.depth3d != depth3d ||
        oldDelegate.dimFactor != dimFactor;
  }
}

/// Interactive 3D Album Cover / Spinning Vinyl stage for Now Playing.
/// Supports touch 3D perspective tilt, horizontal swipe-to-skip, play/pause
/// spring scale & ambient shadow bloom, and `'penuh' | 'kotak' | 'piringan'`.
class Sonara3dCoverStage extends StatefulWidget {
  final SonaraTrack? track;
  final bool isPlaying;
  final SonaraSettings settings;
  final Color accent;
  final VoidCallback? onSwipeNext;
  final VoidCallback? onSwipePrev;
  final double? maxDimension;

  const Sonara3dCoverStage({
    super.key,
    required this.track,
    required this.isPlaying,
    required this.settings,
    required this.accent,
    this.onSwipeNext,
    this.onSwipePrev,
    this.maxDimension,
  });

  @override
  State<Sonara3dCoverStage> createState() => _Sonara3dCoverStageState();
}

class _Sonara3dCoverStageState extends State<Sonara3dCoverStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _vinylCtrl;
  Offset _tilt = Offset.zero;
  double _swipeDx = 0;

  @override
  void initState() {
    super.initState();
    _vinylCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    _syncSpin();
  }

  bool get _isVinyl => widget.settings.playerCoverStyle == 'piringan';

  void _syncSpin() {
    final shouldSpin = widget.isPlaying &&
        _isVinyl &&
        widget.settings.smoothAnimations &&
        widget.settings.animatedCover;
    if (shouldSpin) {
      if (!_vinylCtrl.isAnimating) _vinylCtrl.repeat();
    } else {
      if (_vinylCtrl.isAnimating) _vinylCtrl.stop();
    }
  }

  @override
  void didUpdateWidget(covariant Sonara3dCoverStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSpin();
  }

  @override
  void dispose() {
    _vinylCtrl.dispose();
    super.dispose();
  }

  void _handlePanUpdate(DragUpdateDetails d, Size box) {
    setState(() {
      if (widget.settings.swipeCoverToChange) {
        _swipeDx = (_swipeDx + d.delta.dx).clamp(-110.0, 110.0);
      }
      if (widget.settings.player3dMotion && box.width > 0 && box.height > 0) {
        final nx = ((d.localPosition.dx / box.width) * 2 - 1).clamp(-1.0, 1.0);
        final ny = ((d.localPosition.dy / box.height) * 2 - 1).clamp(-1.0, 1.0);
        _tilt = Offset(nx * 0.16, -ny * 0.16);
      }
    });
  }

  void _handlePanEnd(DragEndDetails d) {
    final vx = d.velocity.pixelsPerSecond.dx;
    if (widget.settings.swipeCoverToChange) {
      if (_swipeDx < -56 || vx < -520) {
        HapticFeedback.lightImpact();
        widget.onSwipeNext?.call();
      } else if (_swipeDx > 56 || vx > 520) {
        HapticFeedback.lightImpact();
        widget.onSwipePrev?.call();
      }
    }
    setState(() {
      _tilt = Offset.zero;
      _swipeDx = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) == true;
    final style = widget.settings.playerCoverStyle;
    final isFull = style == 'penuh';
    final radius = _isVinyl ? 999.0 : (isFull ? 16.0 : 12.0);
    final playScale = widget.isPlaying ? 1.0 : (isFull ? 0.84 : 0.82);

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(
          widget.maxDimension ?? 420.0,
          math.min(constraints.maxWidth, constraints.maxHeight),
        );
        final boxSize = Size.square(side);

        return Center(
          child: SizedBox(
            width: side,
            height: side,
            child: GestureDetector(
              onPanUpdate: (d) => _handlePanUpdate(d, boxSize),
              onPanEnd: _handlePanEnd,
              onPanCancel: () => setState(() {
                _tilt = Offset.zero;
                _swipeDx = 0;
              }),
              child: TweenAnimationBuilder<Offset>(
                tween: Tween<Offset>(end: _tilt),
                duration: Duration(
                  milliseconds: _tilt == Offset.zero ? 360 : 70,
                ),
                curve: SonaraMotion.smoothOut,
                builder: (context, tilt, child) {
                  final matrix = Matrix4.identity()
                    ..setEntry(3, 2, 0.0016)
                    ..translateByDouble(_swipeDx * 0.32, 0.0, 0.0, 1.0)
                    ..rotateX(reduce ? 0.0 : tilt.dy)
                    ..rotateY(reduce ? 0.0 : tilt.dx + (_swipeDx * 0.0018));
                  return Transform(
                    alignment: Alignment.center,
                    transform: matrix,
                    child: child,
                  );
                },
                child: AnimatedScale(
                  scale: reduce ? 1.0 : playScale,
                  duration: Duration(
                    milliseconds: widget.settings.smoothAnimations ? 420 : 0,
                  ),
                  curve: const Cubic(0.34, 1.36, 0.64, 1.0),
                  child: AnimatedSwitcher(
                    duration: Duration(
                      milliseconds: widget.settings.smoothAnimations ? 320 : 0,
                    ),
                    switchInCurve: SonaraMotion.smoothOut,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.94, end: 1.0)
                            .animate(anim),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(
                        '${widget.track?.id ?? "empty"}_${widget.settings.playerCoverStyle}',
                      ),
                      child: _isVinyl
                          ? _buildVinylDisc(side, reduce)
                          : _buildAlbumSleeve(side, radius),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAlbumSleeve(double side, double radius) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 380),
      curve: SonaraMotion.smoothOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: alphaColor(
              widget.accent,
              widget.isPlaying ? 0.38 : 0.16,
            ),
            blurRadius: widget.isPlaying ? 42 : 20,
            spreadRadius: widget.isPlaying ? 2 : -4,
            offset: Offset(0, widget.isPlaying ? 18 : 10),
          ),
          BoxShadow(
            color: alphaColor(Colors.black, widget.isPlaying ? 0.46 : 0.28),
            blurRadius: widget.isPlaying ? 32 : 18,
            offset: Offset(0, widget.isPlaying ? 14 : 8),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          SonaraArtworkBox(
            artworkUrl: widget.track?.artworkUrl,
            accentHex: widget.track?.accentHex ?? 0xFFFF8C38,
            borderRadius: radius,
            fallbackIcon: Icons.album_rounded,
            iconSize: side * 0.28,
          ),
          // Subtle 3D specular rim & sheen
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: alphaColor(Colors.white, 0.20),
                  width: 0.9,
                ),
                gradient: LinearGradient(
                  begin: Alignment(-0.8 + _tilt.dx * 2, -0.9 - _tilt.dy * 2),
                  end: Alignment.bottomRight,
                  colors: [
                    alphaColor(Colors.white, 0.16),
                    alphaColor(Colors.white, 0.0),
                    alphaColor(Colors.black, 0.14),
                  ],
                  stops: const [0.0, 0.42, 1.0],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVinylDisc(double side, bool reduce) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: alphaColor(widget.accent, widget.isPlaying ? 0.34 : 0.14),
            blurRadius: 38,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: alphaColor(Colors.black, 0.52),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: _vinylCtrl,
        builder: (_, child) => Transform.rotate(
          angle: reduce ? 0 : _vinylCtrl.value * math.pi * 2,
          child: child,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outer vinyl platter + grooves
            CustomPaint(
              size: Size.square(side),
              painter: _VinylGroovePainter(accent: widget.accent),
            ),
            // Center album art label
            SizedBox(
              width: side * 0.46,
              height: side * 0.46,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: alphaColor(Colors.white, 0.24),
                    width: 1.5,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: SonaraArtworkBox(
                    artworkUrl: widget.track?.artworkUrl,
                    accentHex: widget.track?.accentHex ?? 0xFFFF8C38,
                    borderRadius: 999,
                    fallbackIcon: Icons.music_note_rounded,
                    iconSize: side * 0.14,
                  ),
                ),
              ),
            ),
            // Center spindle hole
            Container(
              width: side * 0.065,
              height: side * 0.065,
              decoration: BoxDecoration(
                color: const Color(0xFF0E1016),
                shape: BoxShape.circle,
                border: Border.all(
                  color: alphaColor(Colors.white, 0.45),
                  width: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VinylGroovePainter extends CustomPainter {
  final Color accent;

  const _VinylGroovePainter({required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    // Rich obsidian vinyl body
    final basePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF232630),
          const Color(0xFF12141B),
          const Color(0xFF0A0B0F),
        ],
        stops: const [0.42, 0.78, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, basePaint);

    // Anisotropic diagonal vinyl sheen
    final sheenPaint = Paint()
      ..shader = SweepGradient(
        colors: [
          alphaColor(Colors.white, 0.0),
          alphaColor(Colors.white, 0.11),
          alphaColor(Colors.white, 0.0),
          alphaColor(accent, 0.10),
          alphaColor(Colors.white, 0.0),
          alphaColor(Colors.white, 0.11),
          alphaColor(Colors.white, 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r - 1, sheenPaint);

    // Concentric micro-grooves
    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75
      ..color = alphaColor(Colors.white, 0.07);
    for (double f = 0.54; f <= 0.94; f += 0.045) {
      canvas.drawCircle(center, r * f, groovePaint);
    }

    // Outer rim bevel
    canvas.drawCircle(
      center,
      r - 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = alphaColor(Colors.white, 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant _VinylGroovePainter oldDelegate) =>
      oldDelegate.accent != accent;
}

/// Interactive multi-style Now Playing progress scrubber.
/// Supports `'batang'` (acoustic waveform), `'gelombang'` (living sine wave),
/// and `'garis'` (Apple Music expanding glass bar), plus optional Reff marker.
class SonaraPlayerScrubber extends StatefulWidget {
  final Duration position;
  final Duration duration;
  final Duration? reffStart;
  final bool showReffMarker;
  final String barStyle; // 'batang' | 'gelombang' | 'garis'
  final bool isPlaying;
  final Color accent;
  final String? qualityBadge;
  final ValueChanged<Duration> onSeek;
  final VoidCallback? onTapReff;

  const SonaraPlayerScrubber({
    super.key,
    required this.position,
    required this.duration,
    required this.barStyle,
    required this.isPlaying,
    required this.accent,
    required this.onSeek,
    this.reffStart,
    this.showReffMarker = true,
    this.qualityBadge,
    this.onTapReff,
  });

  @override
  State<SonaraPlayerScrubber> createState() => _SonaraPlayerScrubberState();
}

class _SonaraPlayerScrubberState extends State<SonaraPlayerScrubber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;
  double? _scrubFraction;
  bool _scrubbing = false;
  bool _crossedReff = false;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _syncWave();
  }

  void _syncWave() {
    final active = widget.isPlaying &&
        (widget.barStyle == 'gelombang' || widget.barStyle == 'batang');
    if (active) {
      if (!_waveCtrl.isAnimating) _waveCtrl.repeat();
    } else {
      if (_waveCtrl.isAnimating) _waveCtrl.stop();
    }
  }

  @override
  void didUpdateWidget(covariant SonaraPlayerScrubber oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncWave();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _fmtRem(Duration pos, Duration dur) {
    final rem = dur - pos;
    if (rem.isNegative) return '-0:00';
    return '-${_fmt(rem)}';
  }

  void _updateScrub(double localDx, double width, double? reffFrac) {
    if (width <= 0) return;
    final next = (localDx / width).clamp(0.0, 1.0);
    if (reffFrac != null) {
      final near = (next - reffFrac).abs() < 0.018;
      if (near && !_crossedReff) {
        _crossedReff = true;
        HapticFeedback.selectionClick();
      } else if (!near) {
        _crossedReff = false;
      }
    }
    setState(() {
      _scrubbing = true;
      _scrubFraction = next;
    });
  }

  void _commitScrub() {
    final f = _scrubFraction;
    setState(() {
      _scrubbing = false;
      _scrubFraction = null;
    });
    if (f != null && widget.duration.inMilliseconds > 0) {
      final ms = (widget.duration.inMilliseconds * f).round();
      widget.onSeek(Duration(milliseconds: ms));
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) == true;
    final totalMs = math.max(1, widget.duration.inMilliseconds);
    final liveFrac =
        (widget.position.inMilliseconds / totalMs).clamp(0.0, 1.0);
    final shownFrac = _scrubFraction ?? liveFrac;
    final shownPos = _scrubFraction != null
        ? Duration(milliseconds: (totalMs * shownFrac).round())
        : widget.position;

    final reffMs = widget.reffStart?.inMilliseconds ?? 0;
    final double? reffFrac =
        (widget.showReffMarker && reffMs > 0 && reffMs < totalMs)
            ? (reffMs / totalMs).clamp(0.05, 0.95)
            : null;

    final trackHeight = widget.barStyle == 'batang'
        ? 28.0
        : (widget.barStyle == 'gelombang' ? 24.0 : 20.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            return Semantics(
              slider: true,
              label: 'Posisi pemutaran lagu',
              value: '${(shownFrac * 100).round()}%',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) {
                  _updateScrub(d.localPosition.dx, box.maxWidth, reffFrac);
                  _commitScrub();
                },
                onHorizontalDragStart: (d) =>
                    _updateScrub(d.localPosition.dx, box.maxWidth, reffFrac),
                onHorizontalDragUpdate: (d) =>
                    _updateScrub(d.localPosition.dx, box.maxWidth, reffFrac),
                onHorizontalDragEnd: (_) => _commitScrub(),
                onHorizontalDragCancel: _commitScrub,
                child: SizedBox(
                  height: trackHeight,
                  width: double.infinity,
                  child: AnimatedBuilder(
                    animation: _waveCtrl,
                    builder: (_, __) => CustomPaint(
                      painter: _ScrubberPainter(
                        fraction: shownFrac,
                        reffFraction: reffFrac,
                        style: widget.barStyle,
                        accent: widget.accent,
                        scrubbing: _scrubbing,
                        phase: reduce ? 0.0 : _waveCtrl.value * math.pi * 2,
                        seed: widget.duration.inSeconds,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              _fmt(shownPos),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                color: alphaColor(Colors.white, _scrubbing ? 0.95 : 0.68),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: widget.qualityBadge == null
                  ? const SizedBox.shrink()
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: alphaColor(Colors.white, 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              widget.qualityBadge!,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                color: alphaColor(Colors.white, 0.82),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          if (reffFrac != null && widget.onTapReff != null) ...[
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                widget.onTapReff!();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: alphaColor(widget.accent, 0.24),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: alphaColor(widget.accent, 0.55),
                                    width: 0.8,
                                  ),
                                ),
                                child: const Text(
                                  'Reff',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
            const SizedBox(width: 6),
            Text(
              _fmtRem(shownPos, widget.duration),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                color: alphaColor(Colors.white, _scrubbing ? 0.95 : 0.68),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ScrubberPainter extends CustomPainter {
  final double fraction;
  final double? reffFraction;
  final String style;
  final Color accent;
  final bool scrubbing;
  final double phase;
  final int seed;

  const _ScrubberPainter({
    required this.fraction,
    required this.reffFraction,
    required this.style,
    required this.accent,
    required this.scrubbing,
    required this.phase,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h / 2;
    final playX = (w * fraction).clamp(0.0, w);

    if (style == 'batang') {
      const bars = 44;
      final gap = w / bars;
      final barW = (gap * 0.56).clamp(2.2, 4.5);
      for (int i = 0; i < bars; i++) {
        final t = (i + 0.5) / bars;
        final x = t * w;
        final wave = 0.28 +
            0.44 * ((math.sin(i * 0.72 + seed * 0.13) + 1) / 2) +
            0.24 * ((math.cos(i * 1.37 - seed * 0.07) + 1) / 2);
        final nearHead = (t - fraction).abs() < 0.04;
        final pulse = nearHead ? 0.10 * math.sin(phase * 2) : 0.0;
        final bh = (h * (wave + pulse).clamp(0.22, 0.96));
        final played = t <= fraction;
        final color = played
            ? (scrubbing ? accent : Colors.white)
            : alphaColor(Colors.white, 0.24);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, midY), width: barW, height: bh),
            Radius.circular(barW / 2),
          ),
          Paint()..color = color,
        );
      }
    } else if (style == 'gelombang') {
      // Unplayed calm track
      canvas.drawLine(
        Offset(playX, midY),
        Offset(w, midY),
        Paint()
          ..color = alphaColor(Colors.white, 0.25)
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );
      // Played living sine wave
      if (playX > 2) {
        final path = Path()..moveTo(0, midY);
        final amp = scrubbing ? 5.2 : 3.8;
        for (double x = 0; x <= playX; x += 2.5) {
          final env = math.min(1.0, x / 14) * math.min(1.0, (playX - x) / 10 + 0.25);
          final y = midY + math.sin((x / 18.0) * math.pi - phase) * amp * env;
          path.lineTo(x, y);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = scrubbing ? accent : Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round,
        );
      }
      // Capsule playhead
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(playX.clamp(3.0, w - 3.0), midY),
            width: scrubbing ? 8 : 5,
            height: scrubbing ? 18 : 14,
          ),
          const Radius.circular(99),
        ),
        Paint()..color = Colors.white,
      );
    } else {
      // Apple Music expanding thumb-less capsule bar ('garis')
      final barH = scrubbing ? 11.0 : 5.0;
      final trackRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w / 2, midY), width: w, height: barH),
        Radius.circular(barH / 2),
      );
      canvas.drawRRect(
        trackRect,
        Paint()..color = alphaColor(Colors.white, 0.24),
      );
      if (playX > 0) {
        canvas.save();
        canvas.clipRRect(trackRect);
        canvas.drawRect(
          Rect.fromLTWH(0, midY - barH, playX, barH * 2),
          Paint()
            ..color = scrubbing
                ? Colors.white
                : alphaColor(Colors.white, 0.90),
        );
        canvas.restore();
      }
    }

    // Optional Reff marker tick
    if (reffFraction != null) {
      final rx = (w * reffFraction!).clamp(4.0, w - 4.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(rx, midY),
            width: 3.2,
            height: style == 'batang' ? h * 0.82 : 13,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFFFC857),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScrubberPainter old) {
    return old.fraction != fraction ||
        old.reffFraction != reffFraction ||
        old.style != style ||
        old.accent != accent ||
        old.scrubbing != scrubbing ||
        old.phase != phase ||
        old.seed != seed;
  }
}

/// Inline 16:9 Official Music Video (MV) stage rendered directly inside Now Playing.
class SonaraInlineMvStage extends StatelessWidget {
  final SonaraTrack? track;
  final VideoController? controller;
  final bool loadingMv;
  final Color accent;

  const SonaraInlineMvStage({
    super.key,
    required this.track,
    required this.controller,
    required this.loadingMv,
    required this.accent,
  });

  Future<void> _openExternalYoutube() async {
    final t = track;
    if (t == null) return;
    final vid = t.mvVideoId ?? t.effectiveAudioId;
    final url = (vid != null && vid.isNotEmpty)
        ? 'https://www.youtube.com/watch?v=$vid'
        : 'https://www.youtube.com/results?search_query=${Uri.encodeComponent('${t.title} ${t.artist} official music video')}';
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF07090E),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: alphaColor(Colors.white, 0.20),
              width: 0.9,
            ),
            boxShadow: [
              BoxShadow(
                color: alphaColor(accent, 0.32),
                blurRadius: 34,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color: alphaColor(Colors.black, 0.48),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Base artwork poster while loading or in headless test mode
                Opacity(
                  opacity: controller != null && !loadingMv ? 0.18 : 0.72,
                  child: SonaraArtworkBox(
                    artworkUrl: track?.artworkUrl,
                    accentHex: track?.accentHex ?? 0xFFFF8C38,
                    borderRadius: 0,
                    fallbackIcon: Icons.smart_display_rounded,
                    iconSize: 54,
                  ),
                ),

                if (controller != null)
                  Video(
                    controller: controller!,
                    controls: NoVideoControls,
                    fit: BoxFit.cover,
                    fill: Colors.transparent,
                  ),

                if (loadingMv)
                  Container(
                    color: alphaColor(Colors.black, 0.45),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: alphaColor(const Color(0xFF12151E), 0.82),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: alphaColor(Colors.white, 0.16),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Memuat MV Resmi...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (controller == null)
                  Center(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: alphaColor(Colors.black, 0.62),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _openExternalYoutube,
                      icon: const Icon(Icons.play_circle_fill_rounded, size: 18),
                      label: const Text('Putar MV Resmi'),
                    ),
                  ),

                // Subtle top-left MV badge & top-right external open button
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: alphaColor(Colors.black, 0.54),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: alphaColor(Colors.white, 0.18),
                        width: 0.7,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          track?.hasOfficialMv == true ? 'MV Resmi' : 'Mode Video',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Buka di YouTube',
                    style: IconButton.styleFrom(
                      backgroundColor: alphaColor(Colors.black, 0.46),
                    ),
                    onPressed: _openExternalYoutube,
                    icon: const Icon(
                      Icons.open_in_new_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
