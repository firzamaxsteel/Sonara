import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../music/player_3d_stage.dart';
import '../splash/splash_screen.dart';

const Curve kSonaraSmoothOut = Cubic(0.22, 1.0, 0.36, 1.0);

String _formatDuration(Duration d) {
  final m = d.inMinutes.remainder(60).toString();
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$m:$s';
}

String _indonesianDayDate(DateTime now) {
  const days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu'
  ];
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember'
  ];
  final day = days[(now.weekday - 1).clamp(0, 6)];
  final month = months[(now.month - 1).clamp(0, 11)];
  return '$day, ${now.day} $month';
}

String _timeGreetingHeadline(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 11) return 'Pagi yang\ncerah';
  if (h >= 11 && h < 15) return 'Siang yang\nterang';
  if (h >= 15 && h < 19) return 'Sore yang\nhangat';
  return 'Malam yang\ntenang';
}

String _timeGreetingSub(DateTime now) {
  const days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu'
  ];
  final day = days[(now.weekday - 1).clamp(0, 6)];
  final h = now.hour;
  final period = h >= 5 && h < 11
      ? 'pagi'
      : h < 15
          ? 'siang'
          : h < 19
              ? 'sore'
              : 'malam';
  final clock =
      '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}';
  return 'Lagu jam segini · $day $period, $clock';
}

/// Reusable HD artwork container with graceful gradient fallback
class SonaraArtworkBox extends StatelessWidget {
  final String? artworkUrl;
  final int accentHex;
  final double borderRadius;
  final IconData fallbackIcon;
  final double iconSize;

  const SonaraArtworkBox({
    super.key,
    required this.artworkUrl,
    required this.accentHex,
    this.borderRadius = 12,
    this.fallbackIcon = Icons.music_note_rounded,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(accentHex),
            alphaColor(Color(accentHex), 0.35),
          ],
        ),
      ),
      child: Center(
        child: Icon(fallbackIcon, color: alphaColor(Colors.white, 0.9), size: iconSize),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: (artworkUrl != null && artworkUrl!.isNotEmpty)
          ? Image.network(
              artworkUrl!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) => fallback,
            )
          : fallback,
    );
  }
}

/// Full-bleed cinematic blurred artwork backdrop (adapts smoothly to Dark & Light)
class DesktopAtmosphericBackdrop extends StatelessWidget {
  final SonaraTrack? track;
  final bool enabled;
  final Widget child;

  const DesktopAtmosphericBackdrop({
    super.key,
    required this.track,
    required this.enabled,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? const Color(0xFF0C0D11) : const Color(0xFFF5F3EE);
    final tint = track != null
        ? Color(track!.accentHex)
        : Theme.of(context).colorScheme.primary;
    final art = track?.artworkUrl;

    if (!enabled) return ColoredBox(color: base, child: child);

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: base),
        if (art != null && art.isNotEmpty)
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: ImageFiltered(
                key: ValueKey(art),
                imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Opacity(
                  opacity: isDark ? 0.42 : 0.24,
                  child: Image.network(
                    art,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.45, -0.35),
                radius: 1.15,
                colors: [
                  alphaColor(tint, isDark ? 0.24 : 0.14),
                  alphaColor(base, 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  alphaColor(base, isDark ? 0.28 : 0.22),
                  alphaColor(base, isDark ? 0.78 : 0.72),
                  base,
                ],
                stops: const [0.0, 0.56, 1.0],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Top Desktop bar (Sonara logo, quick search pill, listening minutes pill, theme & profile)
class DesktopTopBar extends ConsumerWidget {
  final VoidCallback onTapSearch;
  final VoidCallback onTapProfile;
  final VoidCallback onToggleTheme;

  const DesktopTopBar({
    super.key,
    required this.onTapSearch,
    required this.onTapProfile,
    required this.onToggleTheme,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final audio = ref.watch(audioEngineProvider);
    final auth = ref.watch(authProvider);
    final initial = auth.session.displayName.trim().isNotEmpty
        ? auth.session.displayName.trim()[0].toUpperCase()
        : 'S';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 24, 0),
      child: Row(
        children: [
          Row(
            children: [
              const SonaraLogoMark(size: 26, showSquircle: true),
              const SizedBox(width: 8),
              Text(
                'Sonara',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                    ),
              ),
            ],
          ),
          const Spacer(),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: onTapSearch,
              child: Container(
                width: 260,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: alphaColor(scheme.surface, isDark ? 0.72 : 0.85),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded,
                        size: 16, color: scheme.onSurface),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cari lagu, artis, atau lirik',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: alphaColor(scheme.surface, isDark ? 0.72 : 0.85),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.local_fire_department_rounded,
                    size: 15, color: scheme.primary),
                const SizedBox(width: 6),
                Text(
                  '${audio.totalWeeklyMinutes} mnt',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
            onPressed: onToggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              size: 19,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTapProfile,
            child: CircleAvatar(
              radius: 16,
              backgroundColor: scheme.primary,
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Desktop Home: Full-Bleed Contextual Hero + Hover-Expanding Accordion Album Strip
class DesktopHomeView extends ConsumerStatefulWidget {
  final VoidCallback onOpenNowPlaying;

  const DesktopHomeView({
    super.key,
    required this.onOpenNowPlaying,
  });

  @override
  ConsumerState<DesktopHomeView> createState() => _DesktopHomeViewState();
}

class _DesktopHomeViewState extends ConsumerState<DesktopHomeView> {
  int _selectedCategory = 0;
  int _hoveredStripIndex = 0;

  static const _categories = [
    'Baru didengar',
    'Kenalan baru',
    'Paling sering',
    'Mix lagu',
    'Hujan + Perasaan',
    'Fokus Belajar',
    'Rilis baru',
  ];

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();

    final tracks = audio.library;
    final nextTrack = tracks.length > 1
        ? tracks[(tracks.indexWhere((t) => t.id == audio.currentTrack?.id) + 1) %
            tracks.length]
        : (tracks.isNotEmpty ? tracks.first : null);

    List<SonaraTrack> computeCategoryTracks() {
      if (tracks.isEmpty) return tracks;
      switch (_selectedCategory) {
        case 1: // Kenalan baru (least played / fresh discoveries)
          return [...tracks]..sort((a, b) => a.playCount.compareTo(b.playCount));
        case 2: // Paling sering
          return [...tracks]..sort((a, b) => b.playCount.compareTo(a.playCount));
        case 3: // Mix lagu (interleaved by artist/index)
          final rev = [...tracks.reversed];
          return rev;
        case 4: // Hujan + Perasaan (slower/ambient/mellow keywords or longer tracks)
          final mellow = tracks
              .where((t) =>
                  t.title.toLowerCase().contains('hujan') ||
                  t.title.toLowerCase().contains('malam') ||
                  t.title.toLowerCase().contains('rain') ||
                  t.title.toLowerCase().contains('chill') ||
                  t.duration.inSeconds >= 210)
              .toList();
          return mellow.isNotEmpty ? mellow : [...tracks]..sort((a, b) => b.duration.compareTo(a.duration));
        case 5: // Fokus Belajar (instrumental / lofi / study / local)
          final focus = tracks
              .where((t) =>
                  t.title.toLowerCase().contains('focus') ||
                  t.title.toLowerCase().contains('fokus') ||
                  t.title.toLowerCase().contains('lofi') ||
                  t.title.toLowerCase().contains('study') ||
                  t.album.toLowerCase().contains('fokus') ||
                  t.isLocalFile)
              .toList();
          return focus.isNotEmpty ? focus : tracks;
        case 6: // Rilis baru (Audius/YouTube newest order)
          return [...tracks]..sort((a, b) => b.id.compareTo(a.id));
        case 0: // Baru didengar
        default:
          return tracks;
      }
    }

    final filteredTracks = computeCategoryTracks();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(92, 82, 28, 112),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Contextual Hero Header + Floating "Berikutnya" mini card
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _timeGreetingSub(now),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _timeGreetingHeadline(now),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontSize: 54,
                            height: 1.04,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.2,
                          ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${tracks.map((t) => t.artist).take(3).join(', ')}, dan ${tracks.length} lagu siap diputar.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 13.5,
                          ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark ? Colors.white : scheme.secondary,
                            foregroundColor: isDark ? Colors.black : Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 22, vertical: 13),
                          ),
                          onPressed: () {
                            if (tracks.isNotEmpty) {
                              notifier.playTrack(tracks.first);
                            }
                          },
                          icon: const Icon(Icons.play_arrow_rounded, size: 20),
                          label: const Text(
                            'Putar',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.outlined(
                          tooltip: 'Putar acak',
                          onPressed: () {
                            notifier.toggleShuffle();
                            notifier.playNext();
                          },
                          icon: const Icon(Icons.shuffle_rounded, size: 19),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final files = await FilePicker.pickFiles(
                              type: FileType.audio,
                            );
                            for (final f in files) {
                              if (f.path != null) {
                                await notifier.addLocalTrack(f.path!, f.name);
                              }
                            }
                          },
                          icon: const Icon(Icons.folder_open_rounded, size: 17),
                          label: const Text('Tambah lokal'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (nextTrack != null)
                SonaraPressable(
                  onTap: () => notifier.playTrack(nextTrack),
                  child: Container(
                      width: 280,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: alphaColor(scheme.surface, isDark ? 0.80 : 0.92),
                        borderRadius: BorderRadius.circular(18),
                        border:
                            Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: SonaraArtworkBox(
                              artworkUrl: nextTrack.artworkUrl,
                              accentHex: nextTrack.accentHex,
                              borderRadius: 12,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Berikutnya · ${trackSourceLabel(nextTrack.source)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontSize: 11),
                                ),
                                Text(
                                  nextTrack.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  nextTrack.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.play_circle_fill_rounded,
                              color: scheme.primary, size: 30),
                        ],
                      ),
                    ),
                ),
            ],
          ),
          const SizedBox(height: 36),

          // Category Tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_categories.length, (i) {
                final active = _selectedCategory == i;
                return Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _selectedCategory = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _categories[i],
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight:
                                  active ? FontWeight.w800 : FontWeight.w600,
                              color: active
                                  ? scheme.onSurface
                                  : alphaColor(scheme.onSurface, 0.55),
                            ),
                          ),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: kSonaraSmoothOut,
                            height: 2.5,
                            width: active ? 28 : 0,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),

          // Hover-Expanding Accordion Album Strip (matches video 00:00-00:06)
          SizedBox(
            height: 248,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: kSonaraSmoothOut,
              child: ListView.separated(
                key: ValueKey('cat_strip_$_selectedCategory'),
                scrollDirection: Axis.horizontal,
                itemCount: filteredTracks.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final t = filteredTracks[i];
                final expanded = _hoveredStripIndex == i;
                final isCurrent = audio.currentTrack?.id == t.id;
                return MouseRegion(
                  onEnter: (_) => setState(() => _hoveredStripIndex = i),
                  child: GestureDetector(
                    onTap: () {
                      notifier.playTrack(t);
                      widget.onOpenNowPlaying();
                    },
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: expanded ? 260 : 180),
                      curve: kSonaraSmoothOut,
                      width: expanded ? 228 : 78,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(t.accentHex),
                            alphaColor(Color(t.accentHex), 0.35),
                          ],
                        ),
                        border: Border.all(
                          color: isCurrent
                              ? Colors.white
                              : alphaColor(Colors.white, 0.16),
                          width: isCurrent ? 1.8 : 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(17),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            SonaraArtworkBox(
                              artworkUrl: t.artworkUrl,
                              accentHex: t.accentHex,
                              borderRadius: 0,
                              iconSize: expanded ? 44 : 20,
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    alphaColor(Colors.black, 0.08),
                                    alphaColor(Colors.black, 0.82),
                                  ],
                                ),
                              ),
                            ),
                            if (expanded)
                              Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: alphaColor(Colors.black, 0.45),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        trackSourceLabel(t.source),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      t.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      t.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: alphaColor(Colors.white, 0.8),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Align(
                                alignment: Alignment.bottomCenter,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: RotatedBox(
                                    quarterTurns: 3,
                                    child: Text(
                                      t.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            ),
          ),
          const SizedBox(height: 32),

          // Row 2: Mix untuk sesi kamu (HD cover cards)
          Text(
            'Mix untuk sesi kamu',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 206,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: math.min(6, tracks.length),
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (_, i) {
                final t = tracks[(i + 1) % tracks.length];
                return SonaraPressable(
                  onTap: () {
                    notifier.playTrack(t);
                    widget.onOpenNowPlaying();
                  },
                  child: SizedBox(
                    width: 156,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 156,
                          height: 146,
                          child: SonaraArtworkBox(
                            artworkUrl: t.artworkUrl,
                            accentHex: t.accentHex,
                            borderRadius: 16,
                            iconSize: 34,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          t.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 28),

          // Row 3: Rekomendasi cepat (2-column compact track grid)
          Text(
            'Rekomendasi cepat',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: math.min(6, tracks.length),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: 68,
              crossAxisSpacing: 14,
              mainAxisSpacing: 10,
            ),
            itemBuilder: (_, i) {
              final t = tracks[i];
              final isFav = audio.isFavorite(t.id);
              final isCurrent = audio.currentTrack?.id == t.id;
              return SonaraPressable(
                hoverScale: 1.012,
                pressScale: 0.985,
                child: Container(
                decoration: BoxDecoration(
                  color: alphaColor(scheme.surface, isDark ? 0.65 : 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: ListTile(
                    leading: SizedBox(
                      width: 44,
                      height: 44,
                      child: SonaraArtworkBox(
                        artworkUrl: t.artworkUrl,
                        accentHex: t.accentHex,
                        borderRadius: 10,
                      ),
                    ),
                    title: Text(
                      t.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      '${t.artist} · ${trackSourceLabel(t.source)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCurrent) ...[
                          SonaraMiniEqBars(
                            isPlaying: audio.isPlaying,
                            color: scheme.primary,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                        ],
                        IconButton(
                          icon: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 18,
                            color: isFav ? scheme.primary : null,
                          ),
                          onPressed: () => notifier.toggleFavorite(t.id),
                        ),
                      ],
                    ),
                    onTap: () {
                      notifier.playTrack(t);
                      widget.onOpenNowPlaying();
                    },
                  ),
                ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Fullscreen Immersive Desktop Now Playing (with Lyrics, Lagu|Video toggle, Queue Drawer, Sound Shape, and Ambient Clock)
class DesktopNowPlayingOverlay extends ConsumerStatefulWidget {
  final VoidCallback onClose;
  final VoidCallback onOpenAmbientClock;

  const DesktopNowPlayingOverlay({
    super.key,
    required this.onClose,
    required this.onOpenAmbientClock,
  });

  @override
  ConsumerState<DesktopNowPlayingOverlay> createState() =>
      _DesktopNowPlayingOverlayState();
}

class _DesktopNowPlayingOverlayState
    extends ConsumerState<DesktopNowPlayingOverlay> {
  bool _showQueue = false;
  bool _showSoundPanel = false;

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final track = audio.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final adjustedMs = audio.position.inMilliseconds + audio.lyricsOffsetMs;
    int activeIdx = 0;
    for (int i = 0; i < audio.lyrics.length; i++) {
      if (adjustedMs >= audio.lyrics[i].timestamp.inMilliseconds) {
        activeIdx = i;
      }
    }

    final baseLyricFont = [26.0, 34.0, 42.0][audio.lyricsSizeIndex.clamp(0, 2)];
    final lyricSizeLabel =
        ['Kecil', 'Sedang', 'Besar'][audio.lyricsSizeIndex.clamp(0, 2)];
    final settings = ref.watch(sonaraSettingsProvider);
    const fg = Colors.white;
    final fgMuted = alphaColor(fg, 0.48);
    final surfaceGlass = alphaColor(const Color(0xFF14161F), 0.72);
    final trackAccent = Color(track.accentHex);

    return Material(
      color: const Color(0xFF080A10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Sonara3dPlayerBackdrop(
            track: track,
            isPlaying: audio.isPlaying,
            settings: settings,
            accent: trackAccent,
          ),
          Stack(
          children: [
            // Main Stage
            Column(
              children: [
                // Top Bar inside Now Playing
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Tutup pemutar penuh',
                        onPressed: widget.onClose,
                        icon: Icon(Icons.keyboard_arrow_down_rounded,
                            color: fg, size: 28),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Diputar dari ${trackSourceLabel(track.source)}',
                            style: TextStyle(
                              color: fgMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            track.album,
                            style: TextStyle(
                              color: fg,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // 3-Mode Player Switcher: Tegak | Klasik | Kartu Kaca
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: surfaceGlass,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: alphaColor(fg, 0.12)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SegmentBtn(
                              label: 'Tegak',
                              active: settings.playerLayout == 'tegak',
                              accent: scheme.primary,
                              fg: fg,
                              onTap: () => ref
                                  .read(sonaraSettingsProvider.notifier)
                                  .update(
                                    settings.copyWith(playerLayout: 'tegak'),
                                  ),
                            ),
                            _SegmentBtn(
                              label: 'Klasik',
                              active: settings.playerLayout == 'klasik',
                              accent: scheme.primary,
                              fg: fg,
                              onTap: () => ref
                                  .read(sonaraSettingsProvider.notifier)
                                  .update(
                                    settings.copyWith(playerLayout: 'klasik'),
                                  ),
                            ),
                            _SegmentBtn(
                              label: 'Kartu Kaca',
                              active: settings.playerLayout == 'kartu_kaca',
                              accent: scheme.primary,
                              fg: fg,
                              onTap: () => ref
                                  .read(sonaraSettingsProvider.notifier)
                                  .update(
                                    settings.copyWith(
                                      playerLayout: 'kartu_kaca',
                                    ),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Lagu | Video Segmented Pill
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: surfaceGlass,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: alphaColor(fg, 0.12),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SegmentBtn(
                              label: 'Lagu',
                              active: !audio.videoMode,
                              accent: scheme.primary,
                              fg: fg,
                              onTap: () => notifier.setVideoMode(false),
                            ),
                            _SegmentBtn(
                              label: 'Video',
                              active: audio.videoMode,
                              accent: scheme.primary,
                              fg: fg,
                              onTap: () => notifier.setVideoMode(true),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Center Split: Lyrics Left + Artwork / Video Right
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: kSonaraSmoothOut,
                    switchOutCurve: Curves.easeIn,
                    child: _showSoundPanel
                        ? DesktopSoundShapeView(
                            key: const ValueKey('sound_panel'),
                            onClose: () =>
                                setState(() => _showSoundPanel = false),
                          )
                        : Padding(
                            key: ValueKey('desk_stage_${settings.playerLayout}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 42,
                              vertical: 12,
                            ),
                            child: _buildDesktopPlayerStage(
                              audio: audio,
                              notifier: notifier,
                              settings: settings,
                              track: track,
                              trackAccent: trackAccent,
                              activeIdx: activeIdx,
                              baseLyricFont: baseLyricFont,
                              lyricSizeLabel: lyricSizeLabel,
                              fg: fg,
                              fgMuted: fgMuted,
                            ),
                          ),
                  ),
                ),

                // Bottom Controls Bar (matches video 00:07-00:11)
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          // Left: Track Info + Like
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        track.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: fg,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        track.artist,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: fgMuted,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Sukai lagu',
                                  onPressed: () =>
                                      notifier.toggleFavorite(track.id),
                                  icon: Icon(
                                    audio.isFavorite(track.id)
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: audio.isFavorite(track.id)
                                        ? scheme.primary
                                        : fg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Center: Transport Controls
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Acak',
                                onPressed: notifier.toggleShuffle,
                                icon: Icon(
                                  Icons.shuffle_rounded,
                                  color: audio.shuffleEnabled
                                      ? scheme.primary
                                      : fgMuted,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Sebelumnya',
                                onPressed: notifier.playPrevious,
                                icon: Icon(Icons.skip_previous_rounded,
                                    color: fg, size: 30),
                              ),
                              const SizedBox(width: 6),
                              IconButton.filled(
                                iconSize: 30,
                                style: IconButton.styleFrom(
                                  backgroundColor: scheme.primary,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: notifier.togglePlayPause,
                                icon: Icon(audio.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'Berikutnya',
                                onPressed: notifier.playNext,
                                icon: Icon(Icons.skip_next_rounded,
                                    color: fg, size: 30),
                              ),
                              IconButton(
                                tooltip: 'Ulangi',
                                onPressed: notifier.toggleRepeatOne,
                                icon: Icon(
                                  Icons.repeat_one_rounded,
                                  color: audio.repeatOne
                                      ? scheme.primary
                                      : fgMuted,
                                ),
                              ),
                            ],
                          ),
                          // Right: Floating Glass Action Pill (Ambient Clock, Queue, Sound, Volume)
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: surfaceGlass,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                      color: alphaColor(fg, 0.12)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Mode Jam Ambient',
                                      onPressed: widget.onOpenAmbientClock,
                                      icon: Icon(Icons.schedule_rounded,
                                          color: scheme.primary, size: 20),
                                    ),
                                    IconButton(
                                      tooltip: 'Antrean',
                                      onPressed: () => setState(
                                          () => _showQueue = !_showQueue),
                                      icon: Icon(
                                        Icons.queue_music_rounded,
                                        color: _showQueue ? scheme.primary : fg,
                                        size: 20,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Bentuk Suara & EQ',
                                      onPressed: () => setState(() =>
                                          _showSoundPanel = !_showSoundPanel),
                                      icon: Icon(
                                        Icons.tune_rounded,
                                        color: _showSoundPanel
                                            ? scheme.primary
                                            : fg,
                                        size: 20,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 82,
                                      child: Slider(
                                        value: audio.volume,
                                        onChanged: notifier.setVolume,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            _formatDuration(audio.position),
                            style: TextStyle(
                              color: fgMuted,
                              fontSize: 12,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                          Expanded(
                            child: Slider(
                              value: audio.position.inSeconds
                                  .clamp(
                                      0, math.max(1, audio.duration.inSeconds))
                                  .toDouble(),
                              max: math
                                  .max(1, audio.duration.inSeconds)
                                  .toDouble(),
                              onChanged: (v) =>
                                  notifier.seek(Duration(seconds: v.round())),
                            ),
                          ),
                          Text(
                            _formatDuration(audio.duration),
                            style: TextStyle(
                              color: fgMuted,
                              fontSize: 12,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Floating Right-Side Antrean (Queue) Glass Drawer (matches video 00:17-00:19)
            Positioned(
              top: 20,
              right: 20,
              bottom: 96,
              width: 340,
              child: IgnorePointer(
                ignoring: !_showQueue,
                child: AnimatedSlide(
                  offset: _showQueue ? Offset.zero : const Offset(0.18, 0),
                  duration: Duration(milliseconds: _showQueue ? 240 : 150),
                  curve: kSonaraSmoothOut,
                  child: AnimatedOpacity(
                    opacity: _showQueue ? 1.0 : 0.0,
                    duration: Duration(milliseconds: _showQueue ? 220 : 140),
                    child: DesktopQueueDrawer(
                      onClose: () => setState(() => _showQueue = false),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        ],
      ),
    );
  }

  Widget _buildDesktopLyricsColumn({
    required AudioState audio,
    required AudioEngineNotifier notifier,
    required SonaraSettings settings,
    required int activeIdx,
    required double baseLyricFont,
    required String lyricSizeLabel,
    required Color fg,
    required Color fgMuted,
    bool centered = false,
  }) {
    final activeText = audio.lyrics.isNotEmpty
        ? audio.lyrics[activeIdx.clamp(0, audio.lyrics.length - 1)].text
        : '';
    return Column(
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: audio.lyrics.isEmpty
              ? Center(
                  child: Text(
                    'Lirik belum tersedia untuk lagu ini',
                    style: TextStyle(
                      color: fgMuted,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              : ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.white,
                      Colors.white,
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.10, 0.88, 1.0],
                  ).createShader(bounds),
                  blendMode: BlendMode.dstIn,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    itemCount: audio.lyrics.length,
                    itemBuilder: (_, i) {
                      final line = audio.lyrics[i];
                      final isActive = i == activeIdx;
                      final dist = (i - activeIdx).abs();
                      Widget textWidget = AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 240),
                        curve: kSonaraSmoothOut,
                        style: TextStyle(
                          fontSize:
                              isActive ? baseLyricFont : baseLyricFont * 0.72,
                          fontWeight:
                              isActive ? FontWeight.w900 : FontWeight.w700,
                          height: 1.18,
                          letterSpacing: isActive ? -0.6 : -0.3,
                          color: isActive
                              ? fg
                              : alphaColor(fg, dist == 1 ? 0.45 : 0.30),
                        ),
                        child: Text(
                          line.text,
                          textAlign:
                              centered ? TextAlign.center : TextAlign.left,
                        ),
                      );
                      if (!isActive &&
                          settings.lyricsLineBlur &&
                          settings.glassBlur) {
                        final sigma = dist == 1 ? 0.9 : (dist == 2 ? 1.8 : 2.8);
                        textWidget = ImageFiltered(
                          imageFilter:
                              ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                          child: textWidget,
                        );
                      }
                      return GestureDetector(
                        onTap: () => notifier.seek(line.timestamp),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: textWidget,
                        ),
                      );
                    },
                  ),
                ),
        ),
        if (settings.lyricsPauseDots && activeText.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '•  •  •',
              style: TextStyle(color: fgMuted, fontSize: 18),
            ),
          ),
        Row(
          mainAxisAlignment:
              centered ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            Text(
              audio.lyricsSource.isNotEmpty
                  ? 'Lirik dari ${audio.lyricsSource}'
                  : 'Lirik dari LRCLIB',
              style: TextStyle(
                color: fgMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 14),
            TextButton(
              onPressed: () =>
                  notifier.setLyricsOffsetMs(audio.lyricsOffsetMs - 500),
              child: Text(
                'Waktu -0.5d',
                style: TextStyle(color: fg, fontSize: 12),
              ),
            ),
            TextButton(
              onPressed: () =>
                  notifier.setLyricsOffsetMs(audio.lyricsOffsetMs + 500),
              child: Text(
                '+0.5d',
                style: TextStyle(color: fg, fontSize: 12),
              ),
            ),
            TextButton(
              onPressed: notifier.cycleLyricsSize,
              child: Text(
                'Ukuran: $lyricSizeLabel',
                style: TextStyle(color: fg, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDesktopPlayerStage({
    required AudioState audio,
    required AudioEngineNotifier notifier,
    required SonaraSettings settings,
    required SonaraTrack track,
    required Color trackAccent,
    required int activeIdx,
    required double baseLyricFont,
    required String lyricSizeLabel,
    required Color fg,
    required Color fgMuted,
  }) {
    final artworkStage = audio.videoMode
        ? SonaraInlineMvStage(
            track: track,
            controller: notifier.videoController,
            loadingMv: audio.loadingMv,
            accent: trackAccent,
          )
        : Sonara3dCoverStage(
            track: track,
            isPlaying: audio.isPlaying,
            settings: settings,
            accent: trackAccent,
            maxDimension: 360,
            onSwipeNext: notifier.playNext,
            onSwipePrev: notifier.playPrevious,
          );

    // MODE 1: TEGAK (Vertikal Editorial di tengah)
    if (settings.playerLayout == 'tegak') {
      final activeLine = audio.lyrics.isNotEmpty
          ? audio.lyrics[activeIdx.clamp(0, audio.lyrics.length - 1)].text
          : '';
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                flex: 7,
                child: Center(child: artworkStage),
              ),
              if (activeLine.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  activeLine,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: fg,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    }

    // MODE 3: KARTU KACA (Spatial 3 Kolom: Sampul | Kartu Kaca Info | Lirik)
    if (settings.playerLayout == 'kartu_kaca') {
      final sigma = settings.glassBlur ? 24.0 : 0.0;
      return Row(
        children: [
          Expanded(
            flex: 32,
            child: Center(child: artworkStage),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 30,
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: settings.playerCardBg == 'foto_sendiri'
                          ? alphaColor(const Color(0xFF141724), 0.78)
                          : Color.alphaBlend(
                              alphaColor(trackAccent, 0.20),
                              alphaColor(Colors.white, 0.14),
                            ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: alphaColor(Colors.white, 0.24),
                        width: 1.0,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: alphaColor(trackAccent, 0.26),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${settings.audioQuality} · ${settings.audioPrecision}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          track.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${track.artist} · ${track.album}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: fgMuted, fontSize: 13.5),
                        ),
                        const SizedBox(height: 18),
                        SonaraPlayerScrubber(
                          position: audio.position,
                          duration: audio.duration,
                          reffStart: track.reffStart,
                          showReffMarker: settings.showReffMarker,
                          barStyle: settings.playerBarStyle,
                          isPlaying: audio.isPlaying,
                          accent: trackAccent,
                          onSeek: notifier.seek,
                          onTapReff: notifier.jumpToReff,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 38,
            child: _buildDesktopLyricsColumn(
              audio: audio,
              notifier: notifier,
              settings: settings,
              activeIdx: activeIdx,
              baseLyricFont: baseLyricFont * 0.84,
              lyricSizeLabel: lyricSizeLabel,
              fg: fg,
              fgMuted: fgMuted,
            ),
          ),
        ],
      );
    }

    // MODE 2: KLASIK (Horizontal 2 Kolom Apple Music: Sampul Kiri + Lirik Kanan)
    return Row(
      children: [
        Expanded(
          flex: 42,
          child: Center(child: artworkStage),
        ),
        const SizedBox(width: 44),
        Expanded(
          flex: 58,
          child: _buildDesktopLyricsColumn(
            audio: audio,
            notifier: notifier,
            settings: settings,
            activeIdx: activeIdx,
            baseLyricFont: baseLyricFont,
            lyricSizeLabel: lyricSizeLabel,
            fg: fg,
            fgMuted: fgMuted,
          ),
        ),
      ],
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool active;
  final Color accent;
  final Color fg;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.label,
    required this.active,
    required this.accent,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: kSonaraSmoothOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: active ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : alphaColor(fg, 0.7),
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}

/// Mandatory Fullscreen Ambient Clock Mode (matches video 00:11-00:16)
class DesktopAmbientClockOverlay extends ConsumerStatefulWidget {
  final VoidCallback onClose;

  const DesktopAmbientClockOverlay({super.key, required this.onClose});

  @override
  ConsumerState<DesktopAmbientClockOverlay> createState() =>
      _DesktopAmbientClockOverlayState();
}

class _DesktopAmbientClockOverlayState
    extends ConsumerState<DesktopAmbientClockOverlay> {
  late DateTime _now;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final track = audio.currentTrack;

    final adjustedMs = audio.position.inMilliseconds + audio.lyricsOffsetMs;
    String activeLyric = '';
    for (final line in audio.lyrics) {
      if (adjustedMs >= line.timestamp.inMilliseconds) {
        activeLyric = line.text;
      }
    }

    final clockText =
        '${_now.hour.toString().padLeft(2, '0')}.${_now.minute.toString().padLeft(2, '0')}';
    final fg = isDark ? Colors.white : const Color(0xFF141824);

    return Material(
      color: Colors.transparent,
      child: DesktopAtmosphericBackdrop(
        track: track,
        enabled: true,
        child: Stack(
          children: [
            // Top-right close button
            Positioned(
              top: 20,
              right: 22,
              child: IconButton(
                tooltip: 'Keluar Mode Ambient',
                onPressed: widget.onClose,
                icon: Icon(Icons.close_rounded, color: fg, size: 26),
              ),
            ),

            // Center: Date + Giant Translucent Glass Clock + Live 1-Line Synced Lyric
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _indonesianDayDate(_now),
                    style: TextStyle(
                      color: alphaColor(fg, 0.85),
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    clockText,
                    style: TextStyle(
                      fontSize: 168,
                      height: 1.0,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -4,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: alphaColor(fg, isDark ? 0.72 : 0.78),
                      shadows: [
                        Shadow(
                          color: alphaColor(
                            track != null
                                ? Color(track.accentHex)
                                : Colors.black,
                            0.35,
                          ),
                          blurRadius: 36,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      activeLyric,
                      key: ValueKey(activeLyric),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: fg,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom-center mini song pill
            if (track != null)
              Positioned(
                bottom: 26,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? alphaColor(const Color(0xFF14161F), 0.72)
                          : alphaColor(Colors.white, 0.84),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: alphaColor(fg, 0.14)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 36,
                          height: 36,
                          child: SonaraArtworkBox(
                            artworkUrl: track.artworkUrl,
                            accentHex: track.accentHex,
                            borderRadius: 9,
                            iconSize: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              track.title,
                              style: TextStyle(
                                color: fg,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              track.artist,
                              style: TextStyle(
                                color: alphaColor(fg, 0.65),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        SonaraMiniEqBars(
                          isPlaying: audio.isPlaying,
                          color: Theme.of(context).colorScheme.primary,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Bottom-right minimal transport controls
            Positioned(
              bottom: 24,
              right: 26,
              child: Row(
                children: [
                  IconButton(
                    onPressed: notifier.playPrevious,
                    icon: Icon(Icons.skip_previous_rounded, color: fg),
                  ),
                  IconButton(
                    onPressed: notifier.togglePlayPause,
                    icon: Icon(
                      audio.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: fg,
                      size: 28,
                    ),
                  ),
                  IconButton(
                    onPressed: notifier.playNext,
                    icon: Icon(Icons.skip_next_rounded, color: fg),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating Right-Side Antrean (Queue) Glass Drawer
class DesktopQueueDrawer extends ConsumerWidget {
  final VoidCallback onClose;

  const DesktopQueueDrawer({super.key, required this.onClose});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: alphaColor(scheme.surface, isDark ? 0.86 : 0.94),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Antrean',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: notifier.clearQueue,
                    child: const Text('Kosongkan'),
                  ),
                  IconButton(
                    onPressed: onClose,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: audio.queue.length,
                  itemBuilder: (_, i) {
                    final t = audio.queue[i];
                    final active = audio.currentTrack?.id == t.id;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: active
                            ? alphaColor(scheme.primary, 0.16)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          dense: true,
                          leading: SizedBox(
                            width: 36,
                            height: 36,
                            child: SonaraArtworkBox(
                              artworkUrl: t.artworkUrl,
                              accentHex: t.accentHex,
                              borderRadius: 8,
                              iconSize: 16,
                            ),
                          ),
                          trailing: active
                              ? SonaraMiniEqBars(
                                  isPlaying: audio.isPlaying,
                                  color: scheme.primary,
                                  size: 14,
                                )
                              : null,
                          title: Text(
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight:
                                  active ? FontWeight.w800 : FontWeight.w600,
                              color: active ? scheme.primary : null,
                            ),
                          ),
                          subtitle: Text(
                            t.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => notifier.playTrack(t),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 16),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Lanjut otomatis'),
                  value: audio.autoContinue,
                  onChanged: notifier.setAutoContinue,
                ),
              ),
              Row(
                children: [
                  const Text('Timer tidur',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  DropdownButton<int>(
                    value: audio.sleepTimerMinutes,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Mati')),
                      DropdownMenuItem(value: 15, child: Text('15 mnt')),
                      DropdownMenuItem(value: 30, child: Text('30 mnt')),
                      DropdownMenuItem(value: 60, child: Text('60 mnt')),
                    ],
                    onChanged: (v) {
                      if (v != null) notifier.setSleepTimer(v);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Visual Waveform Sound Shape View (matches video 00:19-00:22)
class DesktopSoundShapeView extends ConsumerWidget {
  final VoidCallback onClose;

  const DesktopSoundShapeView({super.key, required this.onClose});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(48, 12, 48, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 8),
              Text(
                'Suara',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 30, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Gaya suara',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: soundPresets.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisExtent: 108,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (_, i) {
              final preset = soundPresets[i];
              final active = audio.soundPreset == preset;
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => notifier.selectPreset(preset),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: active
                        ? alphaColor(scheme.primary, 0.16)
                        : alphaColor(scheme.surface, 0.78),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: active
                          ? scheme.primary
                          : Theme.of(context).dividerColor,
                      width: active ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: CustomPaint(
                          size: const Size(double.infinity, 40),
                          painter: _WavePresetPainter(
                            index: i,
                            color: active ? scheme.primary : scheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        preset,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: active ? scheme.primary : null,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: alphaColor(scheme.surface, 0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Ruang dan laju',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(
                          'Ruang: ${(audio.roomReverb * 100).round()}% · Bass: ${audio.bassDb.toStringAsFixed(1)} dB'),
                      Slider(
                        value: audio.roomReverb,
                        onChanged: (v) =>
                            notifier.updateSoundControls(roomReverb: v),
                      ),
                      Slider(
                        value: audio.bassDb,
                        min: -6,
                        max: 6,
                        onChanged: (v) =>
                            notifier.updateSoundControls(bassDb: v),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: alphaColor(scheme.surface, 0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Kecepatan dan oktaf',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(
                          'Kecepatan: ${audio.speedRate.toStringAsFixed(2)}x'),
                      Slider(
                        value: audio.speedRate,
                        min: 0.75,
                        max: 1.35,
                        onChanged: (v) =>
                            notifier.updateSoundControls(speedRate: v),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Lebih rendah'),
                            selected: audio.octaveShift == -1,
                            onSelected: (_) =>
                                notifier.updateSoundControls(octaveShift: -1),
                          ),
                          ChoiceChip(
                            label: const Text('Asli'),
                            selected: audio.octaveShift == 0,
                            onSelected: (_) =>
                                notifier.updateSoundControls(octaveShift: 0),
                          ),
                          ChoiceChip(
                            label: const Text('Lebih tinggi'),
                            selected: audio.octaveShift == 1,
                            onSelected: (_) =>
                                notifier.updateSoundControls(octaveShift: 1),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WavePresetPainter extends CustomPainter {
  final int index;
  final Color color;

  _WavePresetPainter({required this.index, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final path = Path();
    final freq = 1.4 + (index % 5) * 0.75;
    final amp = size.height * (0.18 + ((index + 1) % 4) * 0.09);
    final midY = size.height / 2;
    for (double x = 0; x <= size.width; x += 2) {
      final t = x / size.width;
      final env = math.sin(t * math.pi);
      final y = midY + math.sin(t * math.pi * 2 * freq) * amp * env;
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WavePresetPainter old) =>
      old.index != index || old.color != color;
}

/// Desktop Pustaka View (Hero "Lagu yang kamu suka" + Playlist Grid + Filter Chips)
class DesktopPustakaView extends ConsumerStatefulWidget {
  final VoidCallback onOpenNowPlaying;

  const DesktopPustakaView({super.key, required this.onOpenNowPlaying});

  @override
  ConsumerState<DesktopPustakaView> createState() => _DesktopPustakaViewState();
}

class _DesktopPustakaViewState extends ConsumerState<DesktopPustakaView> {
  String _query = '';
  String _filter = 'Semua';

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final q = _query.trim().toLowerCase();

    final playlists = audio.playlists
        .where((p) => q.isEmpty || p.name.toLowerCase().contains(q))
        .toList();

    final albumMap = <String, List<SonaraTrack>>{};
    final artistMap = <String, List<SonaraTrack>>{};
    for (final t in audio.library) {
      if (q.isEmpty ||
          t.album.toLowerCase().contains(q) ||
          t.artist.toLowerCase().contains(q) ||
          t.title.toLowerCase().contains(q)) {
        albumMap.putIfAbsent(t.album, () => []).add(t);
        artistMap.putIfAbsent(t.artist, () => []).add(t);
      }
    }

    final showPlaylists = _filter == 'Semua' || _filter == 'Playlist';
    final showAlbums = _filter == 'Semua' || _filter == 'Album';
    final showArtists = _filter == 'Semua' || _filter == 'Artis';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(92, 76, 28, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Pustaka',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 32, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              SizedBox(
                width: 240,
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Cari di pustaka',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              for (final chip in const ['Semua', 'Playlist', 'Album', 'Artis'])
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(chip),
                    selected: _filter == chip,
                    onSelected: (_) => setState(() => _filter = chip),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: kSonaraSmoothOut,
            child: Wrap(
              key: ValueKey('pustaka_${_filter}_$q'),
              spacing: 16,
              runSpacing: 16,
              children: [
                if (showPlaylists)
                  SonaraPressable(
                    onTap: () {
                      final fav = audio.library
                          .where((t) => audio.isFavorite(t.id))
                          .toList();
                      if (fav.isNotEmpty) {
                        notifier.playTrack(fav.first);
                        widget.onOpenNowPlaying();
                      }
                    },
                    child: Container(
                      width: 320,
                      height: 196,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            scheme.primary,
                            alphaColor(scheme.primary, 0.55),
                          ],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Icon(Icons.favorite_rounded,
                              color: Colors.white, size: 28),
                          const SizedBox(height: 10),
                          const Text(
                            'Lagu yang\nkamu suka',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              height: 1.1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${audio.favoriteIds.length} lagu tersimpan',
                            style: TextStyle(
                              color: alphaColor(Colors.white, 0.85),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (showPlaylists)
                  for (final pl in playlists)
                    SonaraPressable(
                      onTap: () {
                        final match = audio.library
                            .where((t) => pl.trackIds.contains(t.id))
                            .toList();
                        if (match.isNotEmpty) {
                          notifier.playTrack(match.first);
                          widget.onOpenNowPlaying();
                        }
                      },
                      child: Container(
                        width: 196,
                        height: 196,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: alphaColor(scheme.surface, 0.86),
                          borderRadius: BorderRadius.circular(20),
                          border:
                              Border.all(color: Theme.of(context).dividerColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Color(pl.accentHex),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.queue_music_rounded,
                                    color: Colors.white, size: 34),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              pl.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            Text(
                              'Playlist · ${pl.trackIds.length} lagu',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                if (showAlbums)
                  for (final entry in albumMap.entries)
                    SonaraPressable(
                      onTap: () {
                        notifier.playTrack(entry.value.first);
                        widget.onOpenNowPlaying();
                      },
                      child: Container(
                        width: 196,
                        height: 196,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: alphaColor(scheme.surface, 0.86),
                          borderRadius: BorderRadius.circular(20),
                          border:
                              Border.all(color: Theme.of(context).dividerColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: SonaraArtworkBox(
                                artworkUrl: entry.value.first.artworkUrl,
                                accentHex: entry.value.first.accentHex,
                                borderRadius: 14,
                                fallbackIcon: Icons.album_rounded,
                                iconSize: 34,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              entry.key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            Text(
                              'Album · ${entry.value.length} lagu',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                if (showArtists)
                  for (final entry in artistMap.entries)
                    SonaraPressable(
                      onTap: () {
                        notifier.playTrack(entry.value.first);
                        widget.onOpenNowPlaying();
                      },
                      child: Container(
                        width: 176,
                        height: 196,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: alphaColor(scheme.surface, 0.86),
                          borderRadius: BorderRadius.circular(20),
                          border:
                              Border.all(color: Theme.of(context).dividerColor),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 96,
                              height: 96,
                              child: SonaraArtworkBox(
                                artworkUrl: entry.value.first.artworkUrl,
                                accentHex: entry.value.first.accentHex,
                                borderRadius: 999,
                                fallbackIcon: Icons.person_rounded,
                                iconSize: 36,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              entry.key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                            Text(
                              'Artis · ${entry.value.length} lagu',
                              style: Theme.of(context).textTheme.bodySmall,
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
  }
}

/// Desktop Kamu (Profile & Listening Stats) View (matches video 00:54-00:56)
class DesktopProfileView extends ConsumerWidget {
  final VoidCallback onOpenSettings;

  const DesktopProfileView({super.key, required this.onOpenSettings});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioEngineProvider);
    final settings = ref.watch(sonaraSettingsProvider);
    final auth = ref.watch(authProvider);
    final session = auth.session;
    final initial = session.displayName.trim().isNotEmpty
        ? session.displayName.trim()[0].toUpperCase()
        : 'S';
    final scheme = Theme.of(context).colorScheme;
    final hours = audio.totalWeeklyMinutes ~/ 60;
    final mins = audio.totalWeeklyMinutes % 60;
    const days = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
    final maxMin = math.max(
        1, audio.weeklyMinutes.reduce((a, b) => a > b ? a : b));
    final topTracks = [...audio.library]
      ..sort((a, b) => b.playCount.compareTo(a.playCount));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(92, 76, 28, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kamu',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontSize: 32, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left column: Account + Quick links
              SizedBox(
                width: 280,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: alphaColor(scheme.surface, 0.88),
                        borderRadius: BorderRadius.circular(18),
                        border:
                            Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: scheme.primary,
                                child: Text(initial,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            session.displayName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: alphaColor(
                                                scheme.primary, 0.16),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            session.roleLabel,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: scheme.primary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      session.email.isNotEmpty
                                          ? session.email
                                          : (settings.apiBaseUrl.isEmpty
                                              ? 'Mode Lokal Aktif'
                                              : 'Cloud Sync Terhubung'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () =>
                                ref.read(authProvider.notifier).logout(),
                            icon: Icon(
                              auth.isGuest
                                  ? Icons.login_rounded
                                  : Icons.logout_rounded,
                              size: 16,
                            ),
                            label: Text(
                              auth.isGuest ? 'Masuk / Daftar Akun' : 'Keluar',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: alphaColor(scheme.surface, 0.88),
                        borderRadius: BorderRadius.circular(18),
                        border:
                            Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pekan ini',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$hours jam $mins menit',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 72,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: List.generate(7, (i) {
                                final ratio = audio.weeklyMinutes[i] / maxMin;
                                return Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Container(
                                        width: 16,
                                        height: (44 * ratio).clamp(6, 44),
                                        decoration: BoxDecoration(
                                          color: i == 3
                                              ? scheme.primary
                                              : alphaColor(
                                                  scheme.onSurface, 0.25),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(days[i],
                                          style: const TextStyle(fontSize: 11)),
                                    ],
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),

              // Right column: Top tracks + Source status
              Expanded(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: alphaColor(scheme.surface, 0.88),
                        borderRadius: BorderRadius.circular(18),
                        border:
                            Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Sumber Musik Multi-Jalur',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'YouTube audio penuh & dukungan link Spotify aktif otomatis.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          FilledButton(
                            onPressed: onOpenSettings,
                            child: const Text('Atur Koneksi'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: alphaColor(scheme.surface, 0.88),
                        borderRadius: BorderRadius.circular(18),
                        border:
                            Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Paling sering diputar',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                          const SizedBox(height: 10),
                          for (int i = 0;
                              i < math.min(4, topTracks.length);
                              i++)
                            Material(
                              type: MaterialType.transparency,
                              child: ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                                title: Text(topTracks[i].title),
                                subtitle: Text(topTracks[i].artist),
                                trailing: Text(
                                  '${topTracks[i].playCount}x',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                onTap: () => ref
                                    .read(audioEngineProvider.notifier)
                                    .playTrack(topTracks[i]),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
