import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/sonara_tokens.dart';

/// Signature 5-bar cascading Sonara Soundwave emblem
class SonaraLogoMark extends StatelessWidget {
  final double size;
  final double progress;
  final bool showSquircle;

  const SonaraLogoMark({
    super.key,
    this.size = 96,
    this.progress = 1.0,
    this.showSquircle = true,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SonaraEmblemPainter(
          accent: scheme.primary,
          surface: isDark ? const Color(0xFF141722) : const Color(0xFF1A1D28),
          progress: progress,
          showSquircle: showSquircle,
        ),
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  final bool smoothAnimations;
  final VoidCallback onFinished;

  const SplashScreen({
    super.key,
    required this.smoothAnimations,
    required this.onFinished,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    final duration = widget.smoothAnimations
        ? const Duration(milliseconds: 1350)
        : const Duration(milliseconds: 220);
    _controller = AnimationController(vsync: this, duration: duration);
    _controller.forward().whenComplete(() {
      Future.delayed(const Duration(milliseconds: 180), () {
        if (mounted) widget.onFinished();
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const smoothOut = Cubic(0.22, 1.0, 0.36, 1.0);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0C0E14) : Theme.of(context).scaffoldBackgroundColor,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final emblemT = smoothOut.transform((t / 0.62).clamp(0.0, 1.0));
          final textT = smoothOut.transform(((t - 0.34) / 0.42).clamp(0.0, 1.0));
          final exitFade = t > 0.84 ? (1.0 - ((t - 0.84) / 0.16)).clamp(0.0, 1.0) : 1.0;

          return Opacity(
            opacity: exitFade,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Subtle warm ambient radial glow behind emblem
                Center(
                  child: Container(
                    width: 260 + (60 * emblemT),
                    height: 260 + (60 * emblemT),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          alphaColor(scheme.primary, 0.22 * emblemT),
                          alphaColor(scheme.primary, 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 0.86 + (0.14 * emblemT),
                        child: SonaraLogoMark(
                          size: 108,
                          progress: emblemT,
                          showSquircle: true,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Opacity(
                        opacity: textT,
                        child: Transform.translate(
                          offset: Offset(0, 10 * (1.0 - textT)),
                          child: Column(
                            children: [
                              Text(
                                'Sonara',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      fontSize: 30,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.4,
                                    ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Musik, Ruang Belajar, & Perjalanan',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SonaraEmblemPainter extends CustomPainter {
  final Color accent;
  final Color surface;
  final double progress;
  final bool showSquircle;

  _SonaraEmblemPainter({
    required this.accent,
    required this.surface,
    required this.progress,
    required this.showSquircle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (showSquircle) {
      final outer = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        Radius.circular(w * 0.24),
      );
      canvas.drawRRect(outer, Paint()..color = surface);

      final inner = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.04, h * 0.04, w * 0.92, h * 0.92),
        Radius.circular(w * 0.20),
      );
      canvas.drawRRect(
        inner,
        Paint()
          ..color = alphaColor(Colors.white, 0.10)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, w * 0.012),
      );
    }

    // 5 cascading rounded acoustic bars matching the Sonara app icon
    final specs = const [
      (x: 0.24, top: 0.27, height: 0.24),
      (x: 0.37, top: 0.19, height: 0.40),
      (x: 0.50, top: 0.35, height: 0.30),
      (x: 0.63, top: 0.42, height: 0.40),
      (x: 0.76, top: 0.49, height: 0.24),
    ];

    final barWidth = w * 0.095;
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFFFFB25E),
        accent,
      ],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final barPaint = Paint()..shader = shader;

    for (int i = 0; i < specs.length; i++) {
      final s = specs[i];
      final localT = ((progress - (i * 0.08)) / 0.68).clamp(0.0, 1.0);
      if (localT <= 0) continue;
      final bh = h * s.height * localT;
      final centerY = h * (s.top + s.height / 2);
      final rect = Rect.fromCenter(
        center: Offset(w * s.x, centerY),
        width: barWidth,
        height: bh,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(barWidth / 2)),
        barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SonaraEmblemPainter old) {
    return old.progress != progress ||
        old.accent != accent ||
        old.surface != surface ||
        old.showSquircle != showSquircle;
  }
}
