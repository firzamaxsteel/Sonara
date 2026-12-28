import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_tokens.dart';

/// Grouped rounded card container matching Auvalys Settings style.
class AuvalysGroupCard extends StatelessWidget {
  final String? header;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  const AuvalysGroupCard({
    super.key,
    this.header,
    required this.children,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null) ...[
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8, top: 4),
            child: Text(
              header!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
            ),
          ),
        ],
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: padding ?? const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}

/// Interactive row that opens a sub-page or sub-sheet picker.
class AuvalysNavRow extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final String? valueText;
  final VoidCallback onTap;
  final bool showDivider;

  const AuvalysNavRow({
    super.key,
    this.icon,
    this.iconColor,
    required this.title,
    this.subtitle,
    this.valueText,
    required this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subStyle = Theme.of(context).textTheme.bodySmall;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          leading: icon != null
              ? Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: alphaColor(iconColor ?? scheme.primary, 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: iconColor ?? scheme.primary),
                )
              : null,
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
          ),
          subtitle: subtitle != null
              ? Text(subtitle!, style: subStyle, maxLines: 2, overflow: TextOverflow.ellipsis)
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (valueText != null && valueText!.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: Text(
                    valueText!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: subStyle?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: alphaColor(scheme.onSurface, 0.45),
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: icon != null ? 62 : 14,
            endIndent: 14,
            color: alphaColor(Theme.of(context).dividerColor, 0.7),
          ),
      ],
    );
  }
}

/// Option item for modal bottom sheet pickers.
class PickerOption<T> {
  final T value;
  final String label;
  final String? description;
  final IconData? icon;

  const PickerOption({
    required this.value,
    required this.label,
    this.description,
    this.icon,
  });
}

/// Shows a clean Auvalys-style modal bottom sheet with radio choices.
Future<T?> showAuvalysOptionSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required T currentValue,
  required List<PickerOption<T>> options,
  Widget? headerPreview,
}) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: scheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.82,
        ),
        child: SingleChildScrollView(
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
                    color: alphaColor(scheme.onSurface, 0.22),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Text(
                title,
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle, style: Theme.of(ctx).textTheme.bodySmall),
              ],
              if (headerPreview != null) ...[
                const SizedBox(height: 14),
                headerPreview,
              ],
              const SizedBox(height: 12),
              ...options.map((opt) {
                final selected = opt.value == currentValue;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? alphaColor(scheme.primary, 0.14)
                        : alphaColor(scheme.onSurface, 0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? scheme.primary
                          : Theme.of(ctx).dividerColor,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: ListTile(
                    onTap: () => Navigator.pop(ctx, opt.value),
                    leading: opt.icon != null
                        ? Icon(
                            opt.icon,
                            color: selected ? scheme.primary : scheme.onSurface,
                          )
                        : null,
                    title: Text(
                      opt.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                    subtitle: opt.description != null
                        ? Text(opt.description!,
                            style: Theme.of(ctx).textTheme.bodySmall)
                        : null,
                    trailing: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected
                          ? scheme.primary
                          : alphaColor(scheme.onSurface, 0.35),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Live preview of the 3 Card Song player layouts:
/// Tegak (portrait), Klasik (landscape 2-col), Kartu Kaca (landscape 3-col: cover left, glass card center, lyrics right).
class PlayerLayoutThumbnailCard extends StatelessWidget {
  final String layoutKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const PlayerLayoutThumbnailCard({
    super.key,
    required this.layoutKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final phoneBg = isDark ? const Color(0xFF0E1016) : const Color(0xFF1A1D26);
    final isPortrait = layoutKey == 'tegak';

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            SizedBox(
              height: 82,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: isPortrait ? 48 : 88,
                  height: isPortrait ? 78 : 54,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: phoneBg,
                    borderRadius: BorderRadius.circular(11),
                    gradient: layoutKey == 'kartu_kaca'
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              alphaColor(scheme.primary, 0.50),
                              const Color(0xFF141722),
                            ],
                          )
                        : null,
                    border: Border.all(
                      color: selected
                          ? scheme.primary
                          : alphaColor(scheme.onSurface, 0.22),
                      width: selected ? 2.0 : 1.0,
                    ),
                  ),
                  child: _buildMiniMock(layoutKey, scheme.primary),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? scheme.onSurface : alphaColor(scheme.onSurface, 0.72),
              ),
            ),
            const SizedBox(height: 6),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: selected
                  ? scheme.primary
                  : alphaColor(scheme.onSurface, 0.35),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniMock(String key, Color accent) {
    if (key == 'tegak') {
      return Column(
        children: [
          Expanded(
            flex: 6,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent,
                    const Color(0xFF182230),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 3,
            width: 24,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 3),
          Container(
            height: 2.5,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.55,
              child: Container(color: accent),
            ),
          ),
          const SizedBox(height: 3),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Icon(Icons.skip_previous_rounded, size: 7, color: Colors.white70),
              Icon(Icons.play_arrow_rounded, size: 9, color: Colors.white),
              Icon(Icons.skip_next_rounded, size: 7, color: Colors.white70),
            ],
          ),
        ],
      );
    }
    if (key == 'klasik') {
      // Horizontal 2-column: left cover + controls, right lyrics
      return Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    gradient: LinearGradient(
                      colors: [accent, const Color(0xFF282D3D)],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  height: 2.5,
                  width: 20,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 3),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.skip_previous_rounded, size: 7, color: Colors.white70),
                    Icon(Icons.play_arrow_rounded, size: 9, color: Colors.white),
                    Icon(Icons.skip_next_rounded, size: 7, color: Colors.white70),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 5,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 2.5, width: 22, color: Colors.white38),
                const SizedBox(height: 3),
                Container(height: 3, width: 28, color: Colors.white),
                const SizedBox(height: 3),
                Container(height: 2.5, width: 20, color: Colors.white38),
              ],
            ),
          ),
        ],
      );
    }
    // Kartu Kaca: Horizontal 3-column (left cover, center frosted glass card, right lyrics)
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [accent, const Color(0xFF1F2433)],
              ),
            ),
          ),
        ),
        const SizedBox(width: 3),
        Expanded(
          flex: 3,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: alphaColor(Colors.white, 0.22),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: alphaColor(Colors.white, 0.35), width: 0.6),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(height: 2, width: 14, color: Colors.white),
                const SizedBox(height: 2.5),
                Container(height: 1.8, width: 16, color: accent),
                const SizedBox(height: 2.5),
                const Icon(Icons.play_arrow_rounded, size: 7, color: Colors.white),
              ],
            ),
          ),
        ),
        const SizedBox(width: 3),
        Expanded(
          flex: 3,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 2, width: 16, color: Colors.white38),
              const SizedBox(height: 2.5),
              Container(height: 2.5, width: 18, color: Colors.white),
              const SizedBox(height: 2.5),
              Container(height: 2, width: 14, color: Colors.white38),
            ],
          ),
        ),
      ],
    );
  }
}

/// Live Lyrics preview card reacting to style, alignment, duet, density, and dim.
class LyricsLivePreviewCard extends StatelessWidget {
  final SonaraSettings settings;

  const LyricsLivePreviewCard({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final align = settings.lyricsAlign == 'tengah'
        ? CrossAxisAlignment.center
        : settings.lyricsAlign == 'kanan'
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start;
    final textAlign = settings.lyricsAlign == 'tengah'
        ? TextAlign.center
        : settings.lyricsAlign == 'kanan'
            ? TextAlign.right
            : TextAlign.left;
    final gap = settings.lyricsDensity == 'rapat'
        ? 4.0
        : settings.lyricsDensity == 'lega'
            ? 14.0
            : 8.0;
    final isChat = settings.lyricsStyle == 'chat';
    final dimColor = settings.dimOtherLines
        ? alphaColor(Colors.white, 0.36)
        : alphaColor(Colors.white, 0.78);

    Widget lineBox(String text, {required bool active, bool secondSinger = false}) {
      final useRight = settings.dualSideDuet && secondSinger;
      final content = Text(
        text,
        textAlign: useRight ? TextAlign.right : textAlign,
        style: TextStyle(
          fontSize: active ? 16 : 13.5,
          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          color: active ? Colors.white : dimColor,
        ),
      );
      if (!isChat) {
        return Align(
          alignment: useRight
              ? Alignment.centerRight
              : (settings.lyricsAlign == 'tengah'
                  ? Alignment.center
                  : settings.lyricsAlign == 'kanan'
                      ? Alignment.centerRight
                      : Alignment.centerLeft),
          child: content,
        );
      }
      return Align(
        alignment: useRight ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: active
                ? alphaColor(scheme.primary, 0.32)
                : alphaColor(Colors.white, 0.08),
            borderRadius: BorderRadius.circular(14),
            border: active
                ? Border.all(color: alphaColor(scheme.primary, 0.6))
                : null,
          ),
          child: content,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1A1E2A),
            alphaColor(scheme.primary, 0.25),
            const Color(0xFF10131C),
          ],
        ),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: align,
        children: [
          lineBox('Lampu turun pelan-pelan', active: false),
          SizedBox(height: gap),
          lineBox('Suara kamu tiba di baris ini', active: true),
          if (settings.lyricsRomanizationMode == 'di_bawah') ...[
            const SizedBox(height: 2),
            Text(
              'su-a-ra ka-mu ti-ba di ba-ris i-ni',
              style: TextStyle(
                fontSize: 11,
                color: alphaColor(scheme.primary, 0.9),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          SizedBox(height: gap),
          lineBox('Aku jawab dari seberang', active: false, secondSinger: true),
          if (settings.lyricsPauseDots) ...[
            SizedBox(height: gap),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                3,
                (i) => Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: i == 1 ? scheme.primary : Colors.white38,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Live Dynamic Island capsule + expanded card preview.
class DynamicIslandLivePreview extends StatelessWidget {
  final SonaraSettings settings;
  final bool showExpandedCard;

  const DynamicIslandLivePreview({
    super.key,
    required this.settings,
    this.showExpandedCard = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLight = settings.diSurfaceStyle == 'putih' ||
        settings.dynamicIslandPreset == 'Siang';
    final bg = settings.diSurfaceStyle == 'gradasi'
        ? null
        : (isLight
            ? const Color(0xF2FFFFFF)
            : settings.diSurfaceStyle == 'buram' || settings.diSurfaceStyle == 'bening'
                ? alphaColor(const Color(0xFF1C202B), 0.72)
                : const Color(0xFF0E1016));
    final fg = isLight ? const Color(0xFF14161D) : Colors.white;
    final eqColor = settings.diEqColorMode == 'aksen' ? scheme.primary : fg;
    final capRadius = settings.diRadiusDp >= 22 ? 999.0 : settings.diRadiusDp;
    final coverRadius = settings.diCoverShape == 'bulat' ||
            settings.diCoverShape == 'piringan'
        ? 999.0
        : 6.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: alphaColor(scheme.onSurface, 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        children: [
          // Capsule preview
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: settings.diCapsuleWidthDp.clamp(170, 310),
            height: settings.diCapsuleHeightDp.clamp(30, 50),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: bg,
              gradient: settings.diSurfaceStyle == 'gradasi'
                  ? LinearGradient(
                      colors: [
                        alphaColor(scheme.primary, 0.85),
                        const Color(0xFF171A26),
                      ],
                    )
                  : null,
              borderRadius: BorderRadius.circular(capRadius),
              border: settings.diRimLight
                  ? Border.all(color: alphaColor(scheme.primary, 0.8), width: 1.4)
                  : Border.all(color: alphaColor(fg, 0.14)),
              boxShadow: settings.diGlowPercent > 5
                  ? [
                      BoxShadow(
                        color: alphaColor(
                          scheme.primary,
                          (settings.diGlowPercent / 100.0) * 0.35,
                        ),
                        blurRadius: 16,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                if (settings.diShowCover) ...[
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(coverRadius),
                    ),
                    child: const Icon(Icons.music_note_rounded,
                        size: 13, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    settings.diCapsuleTextMode == 'tanpa'
                        ? ''
                        : settings.diCapsuleTextMode == 'judul'
                            ? 'Starboy — The Weeknd'
                            : 'Suara kamu tiba di baris ini...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (settings.diShowEq) ...[
                  const SizedBox(width: 8),
                  _MiniEqVisual(shape: settings.diEqShape, color: eqColor),
                ],
              ],
            ),
          ),
          if (showExpandedCard) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isLight ? Colors.white : const Color(0xFF141722),
                borderRadius: BorderRadius.circular(
                  settings.diCardRadiusMode == 'kecil'
                      ? 12
                      : settings.diCardRadiusMode == 'sedang'
                          ? 18
                          : 24,
                ),
                border: Border.all(
                  color: settings.diRimLight
                      ? alphaColor(scheme.primary, 0.55)
                      : alphaColor(fg, 0.12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(coverRadius + 4),
                        ),
                        child: const Icon(Icons.album_rounded,
                            color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Starboy',
                              style: TextStyle(
                                  color: fg,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5),
                            ),
                            if (settings.diCardShowArtist)
                              Text(
                                'The Weeknd · Daft Punk',
                                style: TextStyle(
                                    color: alphaColor(fg, 0.62), fontSize: 11.5),
                              ),
                          ],
                        ),
                      ),
                      if (settings.diCardShowLikeBtn)
                        Icon(
                          settings.diCardIconStyle == 'isi'
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                    ],
                  ),
                  if (settings.diCardShowLyrics) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Baris lirik berjalan di sini saat lagu diputar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: alphaColor(fg, 0.8),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (settings.diCardShowTime &&
                      settings.diCardLayout == 'kartu') ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('1:04',
                            style: TextStyle(
                                color: alphaColor(fg, 0.55), fontSize: 10.5)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: 0.42,
                              minHeight: 4,
                              backgroundColor: alphaColor(fg, 0.14),
                              valueColor: AlwaysStoppedAnimation(scheme.primary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('-2:28',
                            style: TextStyle(
                                color: alphaColor(fg, 0.55), fontSize: 10.5)),
                      ],
                    ),
                  ],
                  if (settings.diCardShowPlayBtn) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.skip_previous_rounded, color: fg, size: 22),
                        const SizedBox(width: 18),
                        Icon(Icons.pause_circle_filled_rounded,
                            color: scheme.primary, size: 28),
                        const SizedBox(width: 18),
                        Icon(Icons.skip_next_rounded, color: fg, size: 22),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Preset: ${settings.dynamicIslandPreset} • Lebar ${settings.diCapsuleWidthDp.round()} dp',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _MiniEqVisual extends StatelessWidget {
  final String shape;
  final Color color;

  const _MiniEqVisual({required this.shape, required this.color});

  @override
  Widget build(BuildContext context) {
    if (shape == 'titik') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          3,
          (i) => Container(
            width: 4,
            height: 4,
            margin: const EdgeInsets.only(left: 2),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      );
    }
    if (shape == 'gelombang') {
      return Icon(Icons.graphic_eq_rounded, size: 16, color: color);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [6.0, 12.0, 8.0, 11.0]
          .map(
            (h) => Container(
              width: 2.2,
              height: h,
              margin: const EdgeInsets.only(left: 1.8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          )
          .toList(),
    );
  }
}

/// Live Mini Player Material Preview card.
class MiniPlayerMaterialPreview extends StatelessWidget {
  final String material;

  const MiniPlayerMaterialPreview({super.key, required this.material});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Color? bg;
    Gradient? grad;
    Color fg = Colors.white;

    switch (material) {
      case 'polos':
        bg = Theme.of(context).colorScheme.surface;
        fg = Theme.of(context).colorScheme.onSurface;
        break;
      case 'warna_lagu':
        bg = Color.alphaBlend(alphaColor(scheme.primary, 0.72), const Color(0xFF141722));
        break;
      case 'sampul':
        grad = LinearGradient(
          colors: [
            alphaColor(scheme.primary, 0.7),
            const Color(0xFF1D2436),
          ],
        );
        break;
      case 'malam':
        bg = const Color(0xFF0A0B0F);
        break;
      default: // kaca
        bg = alphaColor(const Color(0xFF1C202E), 0.76);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bg,
        gradient: grad,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: material == 'kaca'
              ? alphaColor(Colors.white, 0.24)
              : Theme.of(context).dividerColor,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.music_note_rounded,
                color: Colors.white, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Starboy',
                  style: TextStyle(
                      color: fg, fontWeight: FontWeight.w800, fontSize: 13),
                ),
                Text(
                  'The Weeknd • Gaya: ${material.replaceAll('_', ' ')}',
                  style: TextStyle(color: alphaColor(fg, 0.68), fontSize: 11),
                ),
              ],
            ),
          ),
          Icon(Icons.pause_rounded, color: fg, size: 22),
          const SizedBox(width: 6),
          Icon(Icons.skip_next_rounded, color: fg, size: 22),
        ],
      ),
    );
  }
}

/// Live 9-Bar Performance Visual Card (matches Auvalys Performa screenshot).
class PerformanceBarsCard extends StatelessWidget {
  final SonaraSettings settings;

  const PerformanceBarsCard({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final flags = [
      settings.glassBlur,
      settings.glassLens,
      settings.lyricsLineBlur,
      settings.animatedCover,
      settings.smoothAnimations,
      settings.highRefreshRate,
      settings.highImageQuality,
      settings.preloadScreens,
      settings.exportVideoQuality == '1080p',
    ];
    const heights = [22.0, 32.0, 26.0, 38.0, 30.0, 42.0, 28.0, 34.0, 36.0];

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${settings.activeEffectCount} dari 9 efek aktif',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: alphaColor(scheme.primary, 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  settings.performanceMode.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(9, (i) {
                final on = flags[i];
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 14,
                  height: on ? heights[i] : 10,
                  decoration: BoxDecoration(
                    color: on
                        ? scheme.primary
                        : alphaColor(scheme.onSurface, 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Tes ponsel terakhir: ${settings.lastBenchmarkResult}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Compact Equalizer Curve Preview for Pemutaran -> Bentuk suara.
class EqualizerCurvePreview extends StatelessWidget {
  final String preset;
  final double preampDb;

  const EqualizerCurvePreview({
    super.key,
    required this.preset,
    required this.preampDb,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 86,
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: alphaColor(scheme.onSurface, 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: CustomPaint(
        painter: _EqCurvePainter(
          accent: scheme.primary,
          seed: preset.hashCode,
          preampDb: preampDb,
        ),
      ),
    );
  }
}

class _EqCurvePainter extends CustomPainter {
  final Color accent;
  final int seed;
  final double preampDb;

  _EqCurvePainter({
    required this.accent,
    required this.seed,
    required this.preampDb,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = alphaColor(accent, 0.16)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      gridPaint,
    );

    final path = Path();
    final shift = (preampDb / 12.0) * (size.height * 0.25);
    final phase = (seed % 7) * 0.6;
    for (double x = 0; x <= size.width; x += 3) {
      final t = x / size.width;
      final y = (size.height / 2) -
          shift +
          math.sin(t * math.pi * 2.2 + phase) * (size.height * 0.26);
      if (x == 0) {
        path.moveTo(x, y.clamp(4, size.height - 4));
      } else {
        path.lineTo(x, y.clamp(4, size.height - 4));
      }
    }

    final stroke = Paint()
      ..color = accent
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _EqCurvePainter old) =>
      old.seed != seed || old.preampDb != preampDb || old.accent != accent;
}
