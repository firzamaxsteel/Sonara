import 'package:flutter/material.dart';
import '../theme/sonara_tokens.dart';

class CurvedNavItem {
  final IconData icon;
  final String label;

  const CurvedNavItem({required this.icon, required this.label});
}

/// Floating curved-notch navigation bar with an elevated active circular bubble.
/// Matches the clean concave scoop pill reference while adapting to Dark & Light themes.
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
    final barBg = isDark ? const Color(0xFF181C26) : Colors.white;
    final accent = Theme.of(context).colorScheme.primary;
    final activeTextColor = isDark ? Colors.white : const Color(0xFF111318);
    final inactiveColor = isDark ? Colors.white54 : const Color(0xFF6B7280);

    const double barHeight = 64;
    const double bubbleSize = 48;
    const double topOverflow = 20;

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
              duration: const Duration(milliseconds: 240),
              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
              builder: (context, centerX, _) {
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: barHeight,
                      child: CustomPaint(
                        painter: _CurvedNotchBarPainter(
                          notchCenterX: centerX,
                          barColor: barBg,
                          borderColor: isDark
                              ? alphaColor(Colors.white, 0.08)
                              : alphaColor(Colors.black, 0.06),
                          shadowColor: alphaColor(
                            Colors.black,
                            isDark ? 0.42 : 0.12,
                          ),
                          notchRadius: 30,
                        ),
                      ),
                    ),
                    Positioned(
                      left: centerX - bubbleSize / 2,
                      top: 0,
                      width: bubbleSize,
                      height: bubbleSize,
                      child: Container(
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: alphaColor(accent, 0.34),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Icon(
                          items[selectedIndex].icon,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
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
                                      size: 20,
                                      color: inactiveColor,
                                    )
                                  else
                                    const SizedBox(height: 20),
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
                                            ? FontWeight.w700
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
  final Color borderColor;
  final Color shadowColor;
  final double notchRadius;

  _CurvedNotchBarPainter({
    required this.notchCenterX,
    required this.barColor,
    required this.borderColor,
    required this.shadowColor,
    required this.notchRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double corner = 24.0;
    final double w = size.width;
    final double h = size.height;
    final double r = notchRadius;
    final double cx = notchCenterX.clamp(corner + r * 0.8, w - corner - r * 0.8);
    final double notchDepth = 27.0;
    final double spread = r * 1.45;

    final path = Path();
    path.moveTo(corner, 0);

    final leftStart = (cx - spread).clamp(corner, w - corner);
    final rightEnd = (cx + spread).clamp(corner, w - corner);

    path.lineTo(leftStart, 0);
    path.cubicTo(cx - r * 0.92, 0, cx - r * 0.78, notchDepth, cx, notchDepth);
    path.cubicTo(cx + r * 0.78, notchDepth, cx + r * 0.92, 0, rightEnd, 0);

    path.lineTo(w - corner, 0);
    path.quadraticBezierTo(w, 0, w, corner);
    path.lineTo(w, h - corner);
    path.quadraticBezierTo(w, h, w - corner, h);
    path.lineTo(corner, h);
    path.quadraticBezierTo(0, h, 0, h - corner);
    path.lineTo(0, corner);
    path.quadraticBezierTo(0, 0, corner, 0);
    path.close();

    canvas.drawShadow(path, shadowColor, 14, true);
    canvas.drawPath(
      path,
      Paint()
        ..color = barColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _CurvedNotchBarPainter oldDelegate) {
    return oldDelegate.notchCenterX != notchCenterX ||
        oldDelegate.barColor != barColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.shadowColor != shadowColor;
  }
}
