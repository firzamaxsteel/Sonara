import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Shared Sonara motion tokens (asymmetric open/close, smooth deceleration,
/// elastic spring release, and living ambient motion).
class SonaraMotion {
  SonaraMotion._();

  static const Curve smoothOut = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve spring = Cubic(0.34, 1.36, 0.64, 1.0);
  static const Curve elastic = Cubic(0.28, 1.28, 0.48, 1.0);
  static const Curve sheetIn = Cubic(0.18, 0.96, 0.28, 1.0);
  static const Curve smoothIn = Curves.easeIn;

  static const Duration open = Duration(milliseconds: 280);
  static const Duration close = Duration(milliseconds: 170);
  static const Duration hover = Duration(milliseconds: 180);
  static const Duration tapIn = Duration(milliseconds: 85);
  static const Duration tapOut = Duration(milliseconds: 240);
}

/// GPU-composited hover lift + springy tactile press dip for cards, tiles, and pills.
class SonaraPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressScale;
  final double hoverScale;
  final BorderRadius? borderRadius;

  const SonaraPressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressScale = 0.96,
    this.hoverScale = 1.018,
    this.borderRadius,
  });

  @override
  State<SonaraPressable> createState() => _SonaraPressableState();
}

class _SonaraPressableState extends State<SonaraPressable> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed
        ? widget.pressScale
        : (_hovered ? widget.hoverScale : 1.0);
    final duration = _pressed ? SonaraMotion.tapIn : SonaraMotion.tapOut;
    final curve = _pressed ? SonaraMotion.smoothOut : SonaraMotion.elastic;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered || _pressed) {
          setState(() {
            _hovered = false;
            _pressed = false;
          });
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap != null
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: widget.onTap != null
            ? (_) => setState(() => _pressed = false)
            : null,
        onTapCancel: widget.onTap != null
            ? () => setState(() => _pressed = false)
            : null,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: scale,
          duration: duration,
          curve: curve,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Subtle, living ambient aura that gently breathes and drifts so pages feel
/// alive without distracting from content. Automatically pauses when reduced
/// motion is active.
class SonaraLivingGlow extends StatefulWidget {
  final Color color;
  final double maxAlpha;
  final bool enabled;

  const SonaraLivingGlow({
    super.key,
    required this.color,
    required this.maxAlpha,
    this.enabled = true,
  });

  @override
  State<SonaraLivingGlow> createState() => _SonaraLivingGlowState();
}

class _SonaraLivingGlowState extends State<SonaraLivingGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
    if (widget.enabled) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant SonaraLivingGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.enabled && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) == true;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final wave = reduce ? 0.5 : _ctrl.value;
        final driftX = -0.25 + (wave * 0.50);
        final breathAlpha =
            (widget.maxAlpha * (0.86 + wave * 0.24)).clamp(0.0, 0.75);
        final a = (breathAlpha * 255).round();
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(driftX, -0.95),
              radius: 1.15,
              colors: [
                widget.color.withAlpha(a),
                widget.color.withAlpha((a * 0.35).round()),
                widget.color.withAlpha(0),
              ],
              stops: const [0.0, 0.48, 1.0],
            ),
          ),
        );
      },
    );
  }
}

/// Smooth 3-bar audio equalizer that animates organically while [isPlaying] is true.
class SonaraMiniEqBars extends StatefulWidget {
  final bool isPlaying;
  final Color color;
  final double size;

  const SonaraMiniEqBars({
    super.key,
    required this.isPlaying,
    required this.color,
    this.size = 16,
  });

  @override
  State<SonaraMiniEqBars> createState() => _SonaraMiniEqBarsState();
}

class _SonaraMiniEqBarsState extends State<SonaraMiniEqBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 860),
    );
    if (widget.isPlaying) {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SonaraMiniEqBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.isPlaying && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) == true;
    final barW = (widget.size * 0.20).clamp(2.0, 4.0);
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          final t = _ctrl.value * math.pi * 2;
          final heights = (widget.isPlaying && !reduce)
              ? [
                  0.30 + 0.62 * ((math.sin(t) + 1) / 2),
                  0.35 + 0.65 * ((math.sin(t + 2.1) + 1) / 2),
                  0.28 + 0.64 * ((math.sin(t + 4.2) + 1) / 2),
                ]
              : const [0.35, 0.65, 0.42];
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(3, (i) {
              return Container(
                width: barW,
                height: widget.size * heights[i],
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(barW),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
