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

/// Floating Liquid Glass navigation dock inspired by iOS 27 Apple Music,
/// tailored for Sonara's multi-feature tabs with a spring-sliding active pill.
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

    final dockBg = isDark
        ? Color.alphaBlend(
            alphaColor(tint, 0.08),
            alphaColor(const Color(0xFF161821), glassBlur ? 0.72 : 0.96),
          )
        : Color.alphaBlend(
            alphaColor(tint, 0.05),
            alphaColor(Colors.white, glassBlur ? 0.78 : 0.98),
          );

    final pillBg = isDark
        ? Color.alphaBlend(
            alphaColor(accent, 0.22),
            alphaColor(Colors.white, 0.12),
          )
        : Color.alphaBlend(
            alphaColor(accent, 0.14),
            alphaColor(Colors.black, 0.05),
          );

    final activeColor = isDark ? Colors.white : accent;
    final inactiveColor = isDark
        ? alphaColor(Colors.white, 0.56)
        : const Color(0xFF646B7A);

    final barHeight = labelMode == 'tanpa' ? 56.0 : 62.0;
    final sigma = glassBlur ? 28.0 : 0.0;

    final body = Container(
      height: barHeight,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: dockBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark
              ? alphaColor(Colors.white, 0.14)
              : alphaColor(Colors.white, 0.92),
          width: 0.9,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            alphaColor(Colors.white, isDark ? 0.09 : 0.35),
            alphaColor(Colors.white, 0.0),
          ],
          stops: const [0.0, 0.52],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = items.length;
          final slotW = constraints.maxWidth / count;
          final safeIdx = selectedIndex.clamp(0, count - 1);

          return Stack(
            children: [
              // Sliding Liquid Glass active capsule
              AnimatedPositioned(
                duration: const Duration(milliseconds: 340),
                curve: SonaraMotion.spring,
                left: slotW * safeIdx,
                top: 0,
                bottom: 0,
                width: slotW,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: alphaColor(
                        isDark ? Colors.white : accent,
                        isDark ? 0.16 : 0.22,
                      ),
                      width: 0.8,
                    ),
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
                              scale: active ? 1.08 : 0.96,
                              duration: const Duration(milliseconds: 240),
                              curve: SonaraMotion.spring,
                              child: Icon(
                                item.icon,
                                size: showLabel ? 21 : 23,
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
                                  duration: const Duration(milliseconds: 200),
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
              color: alphaColor(Colors.black, isDark ? 0.38 : 0.10),
              blurRadius: 26,
              offset: const Offset(0, 10),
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
