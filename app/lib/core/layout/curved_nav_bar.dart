import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/sonara_motion.dart';
import '../theme/sonara_tokens.dart';

class CurvedNavItem {
  final IconData icon;
  final String label;

  const CurvedNavItem({required this.icon, required this.label});
}

/// Floating Liquid Glass navigation dock with a fluid elastic sliding pill
/// indicator, specular top rim, and adaptive theme tint.
class SonaraCurvedNavBar extends StatelessWidget {
  final List<CurvedNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final double? maxWidth;
  final bool glassBlur;
  final String labelMode; // 'semua' | 'aktif' | 'tanpa'
  final Color? ambientTint;

  const SonaraCurvedNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    this.maxWidth,
    this.glassBlur = true,
    this.labelMode = 'semua',
    this.ambientTint,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;
    final tint = ambientTint ?? accent;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) == true;

    final dockBg = isDark
        ? Color.alphaBlend(
            alphaColor(tint, 0.12),
            alphaColor(const Color(0xFF141522), glassBlur ? 0.72 : 0.96),
          )
        : Color.alphaBlend(
            alphaColor(tint, 0.06),
            alphaColor(Colors.white, glassBlur ? 0.80 : 0.98),
          );

    final pillGradTop = isDark
        ? Color.alphaBlend(
            alphaColor(accent, 0.42),
            alphaColor(Colors.white, 0.20),
          )
        : Color.alphaBlend(
            alphaColor(accent, 0.22),
            alphaColor(Colors.white, 0.72),
          );

    final pillGradBottom = isDark
        ? Color.alphaBlend(
            alphaColor(accent, 0.24),
            alphaColor(Colors.white, 0.08),
          )
        : Color.alphaBlend(
            alphaColor(accent, 0.14),
            alphaColor(Colors.white, 0.48),
          );

    final activeColor = isDark ? Colors.white : accent;
    final inactiveColor = isDark
        ? alphaColor(Colors.white, 0.56)
        : const Color(0xFF646B7A);

    final barHeight = labelMode == 'tanpa' ? 58.0 : 64.0;
    final sigma = glassBlur ? 30.0 : 0.0;

    final body = Container(
      height: barHeight,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: dockBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark
              ? alphaColor(Colors.white, 0.16)
              : alphaColor(Colors.white, 0.94),
          width: 1.0,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            alphaColor(Colors.white, isDark ? 0.12 : 0.44),
            alphaColor(Colors.white, 0.0),
          ],
          stops: const [0.0, 0.55],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = items.length;
          final slotW = constraints.maxWidth / count;
          final safeIdx = selectedIndex.clamp(0, count - 1);

          return Stack(
            children: [
              // Fluid Elastic Sliding Liquid Glass Pill Indicator
              AnimatedPositioned(
                duration: Duration(milliseconds: reduce ? 0 : 380),
                curve: SonaraMotion.spring,
                left: slotW * safeIdx,
                top: 0,
                bottom: 0,
                width: slotW,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [pillGradTop, pillGradBottom],
                    ),
                    border: Border.all(
                      color: alphaColor(
                        isDark ? Colors.white : accent,
                        isDark ? 0.28 : 0.30,
                      ),
                      width: 0.9,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: alphaColor(accent, isDark ? 0.32 : 0.18),
                        blurRadius: 16,
                        spreadRadius: -2,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: List.generate(count, (i) {
                  final item = items[i];
                  final active = i == safeIdx;
                  final showLabel = labelMode == 'semua' ||
                      (labelMode == 'aktif' && active);

                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: active,
                      label: item.label,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (!active) {
                            HapticFeedback.selectionClick();
                          }
                          onSelect(i);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: active ? 1.10 : 0.94,
                              duration: Duration(milliseconds: reduce ? 0 : 280),
                              curve: SonaraMotion.spring,
                              child: Icon(
                                item.icon,
                                size: showLabel ? 21 : 24,
                                color: active ? activeColor : inactiveColor,
                              ),
                            ),
                            if (showLabel) ...[
                              const SizedBox(height: 2),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: AnimatedDefaultTextStyle(
                                  duration:
                                      Duration(milliseconds: reduce ? 0 : 200),
                                  style: TextStyle(
                                    fontFamily: DefaultTextStyle.of(context)
                                        .style
                                        .fontFamily,
                                    fontSize: 10.5,
                                    letterSpacing: -0.1,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: active ? activeColor : inactiveColor,
                                  ),
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth ?? double.infinity),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: alphaColor(Colors.black, isDark ? 0.42 : 0.12),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: sigma > 0
              ? BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                  child: body,
                )
              : body,
        ),
      ),
    );
  }
}
