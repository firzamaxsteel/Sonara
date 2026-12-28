import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'settings_provider.dart';
import 'sonara_motion.dart';
import 'sonara_tokens.dart';

/// Resolved colors for the current theme. Read once per build:
/// `final c = SonaraColors.of(context);`
class SonaraColors {
  final Color canvas;
  final Color surface;
  final Color ink;
  final Color sub;
  final Color accent;
  final Color hairline;
  final bool isDark;

  const SonaraColors._({
    required this.canvas,
    required this.surface,
    required this.ink,
    required this.sub,
    required this.accent,
    required this.hairline,
    required this.isDark,
  });

  factory SonaraColors.of(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return SonaraColors._(
      canvas: theme.scaffoldBackgroundColor,
      surface: theme.colorScheme.surface,
      ink: theme.colorScheme.onSurface,
      sub: theme.textTheme.bodySmall?.color ??
          alphaColor(theme.colorScheme.onSurface, 0.6),
      accent: theme.colorScheme.primary,
      hairline: isDark
          ? alphaColor(Colors.white, 0.08)
          : alphaColor(Colors.black, 0.08),
      isDark: isDark,
    );
  }

  /// Soft fill for pills, inputs and secondary buttons.
  Color get fill =>
      isDark ? alphaColor(Colors.white, 0.08) : alphaColor(Colors.black, 0.05);
}

/// Type scale shared by every music-side screen.
class SonaraType {
  SonaraType._();

  static TextStyle largeTitle(Color c) => TextStyle(
        color: c,
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.9,
        height: 1.1,
      );

  static TextStyle section(Color c) => TextStyle(
        color: c,
        fontSize: 21,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.45,
        height: 1.15,
      );

  static TextStyle rowTitle(Color c) => TextStyle(
        color: c,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
      );

  static TextStyle rowSub(Color c) => TextStyle(
        color: c,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      );

  static TextStyle caption(Color c) => TextStyle(
        color: c,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.05,
      );

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];
}

bool sonaraReduceMotion(BuildContext context, WidgetRef ref) {
  final smooth =
      ref.watch(sonaraSettingsProvider.select((s) => s.smoothAnimations));
  return !smooth || MediaQuery.maybeDisableAnimationsOf(context) == true;
}

/// Fade + rise entrance used for list sections. Plays once per mount and
/// staggers by [index]. Skipped entirely when the user reduces motion.
class SonaraReveal extends ConsumerStatefulWidget {
  final Widget child;
  final int index;
  final double rise;

  const SonaraReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.rise = 22,
  });

  @override
  ConsumerState<SonaraReveal> createState() => _SonaraRevealState();
}

class _SonaraRevealState extends ConsumerState<SonaraReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  Timer? _delay;

  @override
  void initState() {
    super.initState();
    final wait = Duration(milliseconds: (widget.index * 55).clamp(0, 440));
    _delay = Timer(wait, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (sonaraReduceMotion(context, ref)) return widget.child;
    final curved = CurvedAnimation(parent: _ctrl, curve: SonaraMotion.smoothOut);
    return AnimatedBuilder(
      animation: curved,
      child: widget.child,
      builder: (_, child) {
        final t = curved.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * widget.rise),
            child: child,
          ),
        );
      },
    );
  }
}

/// Frosted surface with a hairline rim and a faint top highlight.
class SonaraGlass extends ConsumerWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final Color? tint;
  final double blur;
  final bool shadow;
  final BoxShape shape;

  const SonaraGlass({
    super.key,
    required this.child,
    this.radius = 22,
    this.padding,
    this.tint,
    this.blur = 24,
    this.shadow = true,
    this.shape = BoxShape.rectangle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glassOn = ref.watch(sonaraSettingsProvider.select((s) => s.glassBlur));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = tint ??
        (isDark
            ? alphaColor(const Color(0xFF1E1F26), glassOn ? 0.62 : 0.96)
            : alphaColor(Colors.white, glassOn ? 0.70 : 0.97));
    final isCircle = shape == BoxShape.circle;
    final borderRadius = isCircle ? null : BorderRadius.circular(radius);

    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        color: base,
        shape: shape,
        borderRadius: borderRadius,
        border: Border.all(
          color: isDark
              ? alphaColor(Colors.white, 0.11)
              : alphaColor(Colors.white, 0.85),
          width: 0.8,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            alphaColor(Colors.white, isDark ? 0.07 : 0.22),
            alphaColor(Colors.white, 0.0),
          ],
          stops: const [0.0, 0.55],
        ),
      ),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );

    final clipped = isCircle
        ? ClipOval(
            child: glassOn
                ? BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                    child: decorated,
                  )
                : decorated,
          )
        : ClipRRect(
            borderRadius: borderRadius!,
            child: glassOn
                ? BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                    child: decorated,
                  )
                : decorated,
          );

    if (!shadow) return clipped;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: alphaColor(Colors.black, isDark ? 0.30 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: clipped,
    );
  }
}

/// Round glass icon button, the kind Apple floats over artwork.
class SonaraCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final double size;
  final Color? iconColor;
  final Color? tint;
  final bool glass;

  const SonaraCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.size = 40,
    this.iconColor,
    this.tint,
    this.glass = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);
    final glyph = Icon(icon, size: size * 0.5, color: iconColor ?? c.ink);
    final body = glass
        ? SonaraGlass(
            shape: BoxShape.circle,
            shadow: false,
            tint: tint,
            child: SizedBox(width: size, height: size, child: Center(child: glyph)),
          )
        : Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: tint ?? c.fill, shape: BoxShape.circle),
            child: Center(child: glyph),
          );
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: SonaraPressable(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          pressScale: 0.9,
          hoverScale: 1.06,
          child: body,
        ),
      ),
    );
  }
}

/// "Title ›" section header. Tappable when [onTap] is set.
class SonaraSectionHeader extends StatelessWidget {
  final String title;
  final String? caption;
  final VoidCallback? onTap;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const SonaraSectionHeader({
    super.key,
    required this.title,
    this.caption,
    this.onTap,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(0, 26, 0, 12),
  });

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);
    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (caption != null) ...[
          Text(caption!, style: SonaraType.caption(c.sub)),
          const SizedBox(height: 2),
        ],
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SonaraType.section(c.ink),
              ),
            ),
            if (onTap != null)
              Padding(
                padding: const EdgeInsets.only(left: 2, top: 2),
                child: Icon(Icons.chevron_right_rounded, size: 24, color: c.sub),
              ),
          ],
        ),
      ],
    );
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: onTap == null
                  ? head
                  : SonaraPressable(onTap: onTap, pressScale: 0.97, child: head),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Sliding segmented control with a springy thumb.
class SonaraSegmented<T> extends StatelessWidget {
  final List<(T, String)> segments;
  final T value;
  final ValueChanged<T> onChanged;
  final bool onDark;
  final double height;

  const SonaraSegmented({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.onDark = false,
    this.height = 36,
  });

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);
    final idx = segments.indexWhere((s) => s.$1 == value).clamp(0, segments.length - 1);
    final trackColor = onDark ? alphaColor(Colors.black, 0.28) : c.fill;
    final thumbColor = onDark
        ? alphaColor(Colors.white, 0.92)
        : (c.isDark ? alphaColor(Colors.white, 0.16) : Colors.white);
    final activeText = onDark ? const Color(0xFF15161C) : c.ink;
    final idleText = onDark ? alphaColor(Colors.white, 0.72) : c.sub;

    return Container(
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(999),
        border: onDark ? Border.all(color: alphaColor(Colors.white, 0.14)) : null,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / segments.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 380),
                curve: const Cubic(0.34, 1.36, 0.64, 1.0),
                left: w * idx,
                top: 0,
                bottom: 0,
                width: w,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: thumbColor,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: alphaColor(Colors.black, c.isDark ? 0.25 : 0.10),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < segments.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == idx,
                        label: segments[i].$2,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (i != idx) {
                              HapticFeedback.selectionClick();
                              onChanged(segments[i].$1);
                            }
                          },
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              style: TextStyle(
                                color: i == idx ? activeText : idleText,
                                fontSize: 13,
                                fontWeight: i == idx ? FontWeight.w700 : FontWeight.w600,
                                fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                              ),
                              child: Text(segments[i].$2, maxLines: 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Page shell for top-level tabs: large title that hands off to a frosted
/// compact bar while scrolling, plus an ambient glow tinted by [glow].
class SonaraPage extends ConsumerStatefulWidget {
  final String title;
  final String? eyebrow;
  final List<Widget> actions;
  final List<Widget> children;
  final Color? glow;
  final double horizontalPadding;
  final double bottomPadding;
  final Future<void> Function()? onRefresh;

  const SonaraPage({
    super.key,
    required this.title,
    required this.children,
    this.eyebrow,
    this.actions = const [],
    this.glow,
    this.horizontalPadding = 18,
    this.bottomPadding = 188,
    this.onRefresh,
  });

  @override
  ConsumerState<SonaraPage> createState() => _SonaraPageState();
}

class _SonaraPageState extends ConsumerState<SonaraPage> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final glow = widget.glow;

    Widget list = CustomScrollView(
      controller: _scroll,
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            widget.horizontalPadding,
            topInset + 14,
            widget.horizontalPadding,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: _LargeTitle(
              title: widget.title,
              eyebrow: widget.eyebrow,
              actions: widget.actions,
              scroll: _scroll,
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            widget.horizontalPadding,
            4,
            widget.horizontalPadding,
            widget.bottomPadding,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              for (var i = 0; i < widget.children.length; i++)
                SonaraReveal(index: i + 1, child: widget.children[i]),
            ]),
          ),
        ),
      ],
    );

    if (widget.onRefresh != null) {
      list = RefreshIndicator(
        onRefresh: widget.onRefresh!,
        edgeOffset: topInset + 40,
        child: list,
      );
    }

    return Scaffold(
      backgroundColor: c.canvas,
      body: Stack(
        children: [
          if (glow != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 420,
              child: IgnorePointer(
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: glow),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOut,
                  builder: (_, color, __) => AnimatedBuilder(
                    animation: _scroll,
                    builder: (_, __) {
                      final off = _scroll.hasClients ? _scroll.offset : 0.0;
                      final fade = (1 - off / 360).clamp(0.0, 1.0);
                      return Opacity(
                        opacity: fade,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                alphaColor(color ?? c.accent, c.isDark ? 0.30 : 0.20),
                                alphaColor(color ?? c.accent, 0.0),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          list,
          _CompactBar(title: widget.title, scroll: _scroll, topInset: topInset),
        ],
      ),
    );
  }
}

class _LargeTitle extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final List<Widget> actions;
  final ScrollController scroll;

  const _LargeTitle({
    required this.title,
    required this.eyebrow,
    required this.actions,
    required this.scroll,
  });

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);
    return AnimatedBuilder(
      animation: scroll,
      builder: (_, child) {
        final off = scroll.hasClients ? scroll.offset : 0.0;
        // Overscroll stretches the title a little, like iOS.
        final stretch = off < 0 ? (1 + (-off / 900)).clamp(1.0, 1.08) : 1.0;
        final fade = (1 - (off - 10) / 46).clamp(0.0, 1.0);
        return Opacity(
          opacity: fade,
          child: Transform.scale(
            scale: stretch,
            alignment: Alignment.centerLeft,
            child: child,
          ),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null)
                  Text(eyebrow!, style: SonaraType.caption(c.sub)),
                const SizedBox(height: 2),
                Semantics(
                  header: true,
                  child: Text(title, style: SonaraType.largeTitle(c.ink)),
                ),
              ],
            ),
          ),
          for (final a in actions)
            Padding(padding: const EdgeInsets.only(left: 8), child: a),
        ],
      ),
    );
  }
}

class _CompactBar extends StatelessWidget {
  final String title;
  final ScrollController scroll;
  final double topInset;

  const _CompactBar({
    required this.title,
    required this.scroll,
    required this.topInset,
  });

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedBuilder(
        animation: scroll,
        builder: (_, __) {
          final off = scroll.hasClients ? scroll.offset : 0.0;
          final t = ((off - 34) / 28).clamp(0.0, 1.0);
          if (t == 0) return const SizedBox.shrink();
          return IgnorePointer(
            ignoring: t < 0.5,
            child: Opacity(
              opacity: t,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  child: Container(
                    height: topInset + 46,
                    padding: EdgeInsets.only(top: topInset),
                    decoration: BoxDecoration(
                      color: alphaColor(c.canvas, 0.74),
                      border: Border(
                        bottom: BorderSide(color: alphaColor(c.hairline, t)),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Transform.translate(
                      offset: Offset(0, (1 - t) * 6),
                      child: Text(
                        title,
                        style: TextStyle(
                          color: c.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Inset-grouped container (iOS style list group).
class SonaraGroup extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  const SonaraGroup({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.hairline, width: 0.8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          type: MaterialType.transparency,
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }
}

/// iOS-style row with a colored icon tile, title, optional value, chevron.
class SonaraListRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool divider;

  const SonaraListRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.divider = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(left: 14),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconColor,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(0, 13, 12, 13),
                decoration: BoxDecoration(
                  border: divider
                      ? Border(bottom: BorderSide(color: c.hairline, width: 0.8))
                      : null,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SonaraType.rowTitle(c.ink),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SonaraType.rowSub(c.sub),
                            ),
                          ],
                        ],
                      ),
                    ),
                    trailing ??
                        Icon(Icons.chevron_right_rounded, color: c.sub, size: 22),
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
