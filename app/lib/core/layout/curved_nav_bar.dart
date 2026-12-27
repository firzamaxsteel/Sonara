import 'package:flutter/material.dart';
import '../theme/sonara_tokens.dart';

class CurvedNavItem {
  final IconData icon;
  final String label;

  const CurvedNavItem({required this.icon, required this.label});
}

/// Floating curved-notch navigation bar with an elevated active circular bubble.
/// Designed to work cleanly on both Mobile (bottom dock) and Desktop.
class SonaraCurvedNavBar extends StatelessWidget {
  final List<CurvedNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final double? maxWidth;

  const SonaraCurvedNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF181B24) : Colors.white;
    final accent = Theme.of(context).colorScheme.primary;
    final activeTextColor = isDark ? Colors.white : const Color(0xFF111318);
    final inactiveColor = isDark ? Colors.white54 : const Color(0xFF6B7280);

    const double barHeight = 66;
    const double bubbleSize = 50;
    const double topOverflow = 22;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth ?? double.infinity),
      child: SizedBox(
        height: barHeight + topOverflow,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final totalW = constraints.maxWidth;
            final count = items.length;
            final itemW = totalW / count;
            final targetCenterX = itemW * selectedIndex + itemW / 2;

            return TweenAnimationBuilder<double>(
              tween: Tween<double>(end: targetCenterX),
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              builder: (context, centerX, _) {
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Curved notch white/dark bar
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: barHeight,
                      child: CustomPaint(
                        painter: _CurvedNotchBarPainter(
                          notchCenterX: centerX,
                          barColor: barBg,
                          shadowColor: alphaColor(
                            Colors.black,
                            isDark ? 0.42 : 0.12,
                          ),
                          notchRadius: 31,
                        ),
                      ),
                    ),

                    // Floating circular bubble popping up from the notch
                    Positioned(
                      left: centerX - bubbleSize / 2,
                      top: 0,
                      width: bubbleSize,
                      height: bubbleSize,
                      child: Container(
                        decoration: BoxDecoration(
                          color: barBg,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accent,
                            width: 3.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: alphaColor(accent, 0.28),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Icon(
                          items[selectedIndex].icon,
                          color: accent,
                          size: 24,
                        ),
                      ),
                    ),

                    // Tap targets & labels
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: barHeight,
                      child: Row(
                        children: List.generate(count, (i) {
                          final item = items[i];
                          final active = i == selectedIndex;
                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onSelect(i),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (!active)
                                    Icon(
                                      item.icon,
                                      size: 21,
                                      color: inactiveColor,
                                    )
                                  else
                                    const SizedBox(height: 22),
                                  const SizedBox(height: 4),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    child: Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: active
                                            ? FontWeight.w800
                                            : FontWeight.w500,
                                        color: active
                                            ? activeTextColor
                                            : inactiveColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _CurvedNotchBarPainter extends CustomPainter {
  final double notchCenterX;
  final Color barColor;
  final Color shadowColor;
  final double notchRadius;

  _CurvedNotchBarPainter({
    required this.notchCenterX,
    required this.barColor,
    required this.shadowColor,
    required this.notchRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double corner = 22.0;
    final double w = size.width;
    final double h = size.height;
    final double r = notchRadius;
    final double cx = notchCenterX.clamp(corner + r * 0.8, w - corner - r * 0.8);
    final double notchDepth = 28.0;
    final double spread = r * 1.45;

    final path = Path();
    path.moveTo(corner, 0);

    // Top edge up to left shoulder of notch
    final leftStart = (cx - spread).clamp(corner, w - corner);
    final rightEnd = (cx + spread).clamp(corner, w - corner);

    path.lineTo(leftStart, 0);

    // Smooth concave U-notch using cubic beziers
    path.cubicTo(
      cx - r * 0.92,
      0,
      cx - r * 0.78,
      notchDepth,
      cx,
      notchDepth,
    );
    path.cubicTo(
      cx + r * 0.78,
      notchDepth,
      cx + r * 0.92,
      0,
      rightEnd,
      0,
    );

    // Top-right corner
    path.lineTo(w - corner, 0);
    path.quadraticBezierTo(w, 0, w, corner);
    // Right edge & bottom-right corner
    path.lineTo(w, h - corner);
    path.quadraticBezierTo(w, h, w - corner, h);
    // Bottom edge & bottom-left corner
    path.lineTo(corner, h);
    path.quadraticBezierTo(0, h, 0, h - corner);
    // Left edge & top-left corner
    path.lineTo(0, corner);
    path.quadraticBezierTo(0, 0, corner, 0);
    path.close();

    canvas.drawShadow(path, shadowColor, 14, true);
    final paint = Paint()
      ..color = barColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CurvedNotchBarPainter oldDelegate) {
    return oldDelegate.notchCenterX != notchCenterX ||
        oldDelegate.barColor != barColor ||
        oldDelegate.shadowColor != shadowColor;
  }
}
