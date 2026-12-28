import 'dart:async';
import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/services/streak_provider.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../desktop/desktop_experience.dart' show SonaraArtworkBox;
import 'search_screen.dart';

class BerandaScreen extends ConsumerStatefulWidget {
  const BerandaScreen({super.key});

  @override
  ConsumerState<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends ConsumerState<BerandaScreen> {
  String _tasteMode = 'Campur'; // 'Akrab' | 'Campur' | 'Baru'

  String _formattedDate() {
    final now = DateTime.now();
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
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
      'Desember',
    ];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  String _hourLabel() {
    final h = DateTime.now().hour.toString().padLeft(2, '0');
    return 'Sekitar pukul $h.00';
  }

  Widget _fannedCovers(List<SonaraTrack> tracks) {
    final list = tracks.take(3).toList();
    if (list.isEmpty) {
      return Container(
        width: 82,
        height: 62,
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D24),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.music_note_rounded, color: Colors.white70),
      );
    }
    return SizedBox(
      width: 92,
      height: 62,
      child: Stack(
        children: [
          if (list.length > 2)
            Positioned(
              left: 30,
              top: 3,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: SonaraArtworkBox(
                  artworkUrl: list[2].artworkUrl,
                  accentHex: list[2].accentHex,
                  borderRadius: 11,
                  iconSize: 20,
                ),
              ),
            ),
          if (list.length > 1)
            Positioned(
              left: 15,
              top: 2,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: SonaraArtworkBox(
                  artworkUrl: list[1].artworkUrl,
                  accentHex: list[1].accentHex,
                  borderRadius: 11,
                  iconSize: 20,
                ),
              ),
            ),
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: alphaColor(Colors.black, 0.16),
                    blurRadius: 8,
                    offset: const Offset(2, 2),
                  ),
                ],
              ),
              child: SonaraArtworkBox(
                artworkUrl: list[0].artworkUrl,
                accentHex: list[0].accentHex,
                borderRadius: 13,
                iconSize: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _collage2x2(List<SonaraTrack> tracks, {double size = 60}) {
    final items = List.generate(
      4,
      (i) => tracks.isNotEmpty ? tracks[i % tracks.length] : null,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: size,
        height: size,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(child: _miniCell(items[0])),
                  Expanded(child: _miniCell(items[1])),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: _miniCell(items[2])),
                  Expanded(child: _miniCell(items[3])),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniCell(SonaraTrack? t) {
    if (t == null) {
      return Container(color: const Color(0xFF23262F));
    }
    return SonaraArtworkBox(
      artworkUrl: t.artworkUrl,
      accentHex: t.accentHex,
      borderRadius: 0,
      iconSize: 12,
    );
  }

  void _showStreakHealSheet(BuildContext context, StreakState streak) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF181B22) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: Color(0xFFFF7A1A),
                  size: 32,
                ),
                const SizedBox(width: 10),
                Text(
                  'Streak & Heal Bulanan',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Putar minimal satu lagu tiap hari untuk menjaga api tetap menyala. Kalau suatu hari terlewat, kamu punya 5 kali jatah Heal setiap bulan untuk memulihkan streak tanpa mulai dari nol.',
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: alphaColor(const Color(0xFFFF7A1A), 0.10),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${streak.streakDays} hari',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFF7A1A),
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const Text('Streak aktif'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: alphaColor(const Color(0xFF169E74), 0.10),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${streak.healsRemaining} / 5',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF169E74),
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const Text('Sisa Heal bulan ini'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: streak.canHeal
                    ? () async {
                        await ref.read(streakProvider.notifier).healStreak();
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    : null,
                icon: const Icon(Icons.healing_rounded),
                label: Text(
                  streak.canHeal
                      ? 'Pulihkan Streak Sekarang'
                      : (streak.litToday
                          ? 'Api Hari Ini Sudah Menyala'
                          : 'Belum Perlu Heal'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final settings = ref.watch(sonaraSettingsProvider);
    final palette = SonaraPalette.resolve(
      preset: settings.colorPreset,
      mode: settings.brightnessMode,
      systemBrightness: MediaQuery.platformBrightnessOf(context),
    );
    final isDark = palette.brightness == Brightness.dark;
    final pageBg = palette.canvas;
    final cardBg = palette.surface;
    final subtleText = palette.textSecondary;
    final inkText = palette.textPrimary;

    final sortedTracks = _tasteMode == 'Akrab'
        ? ([...audio.library]
          ..sort((a, b) => b.playCount.compareTo(a.playCount)))
        : _tasteMode == 'Baru'
            ? ([...audio.library]
              ..sort((a, b) => a.playCount.compareTo(b.playCount)))
            : audio.library;

    final streak = ref.watch(streakProvider);
    final streakDays = streak.streakDays;

    final artistSummary = audio.library.length >= 2
        ? '${audio.library[0].artist}, ${audio.library[1].artist}, dan lainnya'
        : (audio.library.isNotEmpty
            ? audio.library.first.artist
            : 'Pilihan musik untukmu');

    final tasteSubtitle = _tasteMode == 'Akrab'
        ? 'Lagu yang paling sering kamu putar'
        : _tasteMode == 'Baru'
            ? 'Temuan segar untuk telingamu'
            : 'Akrab dan baru, bergantian';

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 168),
          children: [
            // Top-right Acak pill
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SonaraPressable(
                  onTap: () {
                    notifier.toggleShuffle();
                    notifier.playNext();
                    showNowPlayingSheet(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: alphaColor(Colors.black, isDark ? 0.25 : 0.06),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shuffle_rounded, size: 16, color: inkText),
                        const SizedBox(width: 6),
                        Text(
                          'Acak',
                          style: TextStyle(
                            color: inkText,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Text(
              _formattedDate(),
              style: TextStyle(
                color: subtleText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Home',
              style: TextStyle(
                color: inkText,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 12),
            SonaraPressable(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SearchScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, size: 19, color: subtleText),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Cari lagu, artis, atau album',
                        style: TextStyle(
                          color: subtleText,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Hero Streak Card (TikTok-style + 5x/month Heal)
            SonaraPressable(
              onTap: () => _showStreakHealSheet(context, streak),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: alphaColor(Colors.black, isDark ? 0.22 : 0.045),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      size: 62,
                      color: streak.litToday
                          ? const Color(0xFFFF7A1A)
                          : (streak.canHeal
                              ? const Color(0xFFF59E0B)
                              : (isDark
                                  ? Colors.white24
                                  : const Color(0xFF9CA3AF))),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '$streakDays',
                                style: TextStyle(
                                  color: inkText,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  height: 1.0,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: alphaColor(
                                    const Color(0xFFFF7A1A),
                                    0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Heal ${streak.healsRemaining}/5',
                                  style: const TextStyle(
                                    color: Color(0xFFFF7A1A),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'hari beruntun',
                            style: TextStyle(
                              color: inkText,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            streak.canHeal
                                ? 'Api padam! Ketuk untuk Pulihkan (Heal) streak kamu'
                                : streak.litToday
                                    ? 'Api hari ini menyala! Jaga terus besok ya'
                                    : 'Dengarkan satu lagu untuk menyalakan api pertama',
                            style: TextStyle(
                              color: subtleText,
                              fontSize: 12.5,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (streak.canHeal)
                      FilledButton(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () async {
                          final ok = await ref
                              .read(streakProvider.notifier)
                              .healStreak();
                          if (ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Streak berhasil dipulihkan!'),
                              ),
                            );
                          }
                        },
                        child: const Text('Heal'),
                      )
                    else
                      Icon(Icons.chevron_right_rounded, color: subtleText),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Lagu jam segini
            Text(
              _hourLabel(),
              style: TextStyle(
                color: subtleText,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Lagu jam segini',
              style: TextStyle(
                color: inkText,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 12),
            SonaraPressable(
              onTap: () {
                if (audio.library.isNotEmpty) {
                  notifier.playTrack(audio.library.first);
                  showNowPlayingSheet(context);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: alphaColor(Colors.black, isDark ? 0.22 : 0.045),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _fannedCovers(audio.library),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            artistSummary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: inkText,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${audio.library.length} lagu',
                            style: TextStyle(
                              color: subtleText,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white : const Color(0xFF111318),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        color: isDark ? Colors.black : Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Selera kamu (3 Bento Cards)
            Text(
              'Dari lagu yang kamu putar',
              style: TextStyle(
                color: subtleText,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Selera kamu',
              style: TextStyle(
                color: inkText,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: ['Akrab', 'Campur', 'Baru'].map((mode) {
                final active = _tasteMode == mode;
                final count = mode == 'Baru'
                    ? (audio.library.length ~/ 2).clamp(1, audio.library.length)
                    : audio.library.length;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: mode == 'Baru' ? 0 : 10,
                    ),
                    child: GestureDetector(
                      onTap: () => setState(() => _tasteMode = mode),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        height: active ? 114 : 84,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: active
                              ? (isDark ? Colors.white : const Color(0xFF111318))
                              : cardBg,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: alphaColor(
                                Colors.black,
                                active ? 0.18 : (isDark ? 0.2 : 0.04),
                              ),
                              blurRadius: active ? 18 : 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (active)
                              Align(
                                alignment: Alignment.topRight,
                                child: Icon(
                                  Icons.play_arrow_rounded,
                                  size: 18,
                                  color: isDark ? Colors.black : Colors.white,
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mode,
                                  style: TextStyle(
                                    color: active
                                        ? (isDark ? Colors.black : Colors.white)
                                        : inkText,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$count lagu',
                                  style: TextStyle(
                                    color: active
                                        ? (isDark
                                            ? Colors.black54
                                            : Colors.white70)
                                        : subtleText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // 2x2 Collage Mix Card + Clean Track List
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: alphaColor(Colors.black, isDark ? 0.22 : 0.045),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      if (sortedTracks.isNotEmpty) {
                        notifier.playTrack(sortedTracks.first);
                        showNowPlayingSheet(context);
                      }
                    },
                    child: Row(
                      children: [
                        _collage2x2(sortedTracks, size: 58),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tasteSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: inkText,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${sortedTracks.length} lagu',
                                style: TextStyle(
                                  color: subtleText,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white : const Color(0xFF111318),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: isDark ? Colors.black : Colors.white,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (sortedTracks.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Divider(
                      height: 1,
                      color: isDark ? Colors.white10 : const Color(0xFFECEEF2),
                    ),
                    const SizedBox(height: 6),
                    ...sortedTracks.take(10).map((track) {
                      final active = audio.currentTrack?.id == track.id;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 2,
                        ),
                        onTap: () {
                          notifier.playTrack(track);
                          showNowPlayingSheet(context);
                        },
                        leading: SizedBox(
                          width: 46,
                          height: 46,
                          child: SonaraArtworkBox(
                            artworkUrl: track.artworkUrl,
                            accentHex: track.accentHex,
                            borderRadius: 11,
                          ),
                        ),
                        title: Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: active
                                ? const Color(0xFFFF7A1A)
                                : inkText,
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                        subtitle: Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: subtleText,
                            fontSize: 12.5,
                          ),
                        ),
                        trailing: active
                            ? SonaraMiniEqBars(
                                isPlaying: audio.isPlaying,
                                color: const Color(0xFFFF7A1A),
                                size: 16,
                              )
                            : Icon(
                                Icons.more_horiz_rounded,
                                color: subtleText,
                                size: 20,
                              ),
                      );
                    }),
                  ],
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

class PustakaScreen extends ConsumerStatefulWidget {
  const PustakaScreen({super.key});

  @override
  ConsumerState<PustakaScreen> createState() => _PustakaScreenState();
}

class _PustakaScreenState extends ConsumerState<PustakaScreen> {
  String _query = '';
  bool _onlyOffline = false;

  Future<void> _importLocalAudio() async {
    final files = await FilePicker.pickFiles(
      type: FileType.audio,
    );
    if (files.isEmpty) return;
    for (final f in files) {
      if (f.path != null) {
        await ref
            .read(audioEngineProvider.notifier)
            .addLocalTrack(f.path!, f.name);
      }
    }
  }

  Widget _collage2x2(List<SonaraTrack> tracks) {
    final items = List.generate(
      4,
      (i) => tracks.isNotEmpty ? tracks[i % tracks.length] : null,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 56,
        height: 56,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: items[0] == null
                        ? Container(color: const Color(0xFF23262F))
                        : SonaraArtworkBox(
                            artworkUrl: items[0]!.artworkUrl,
                            accentHex: items[0]!.accentHex,
                            borderRadius: 0,
                            iconSize: 12,
                          ),
                  ),
                  Expanded(
                    child: items[1] == null
                        ? Container(color: const Color(0xFF23262F))
                        : SonaraArtworkBox(
                            artworkUrl: items[1]!.artworkUrl,
                            accentHex: items[1]!.accentHex,
                            borderRadius: 0,
                            iconSize: 12,
                          ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: items[2] == null
                        ? Container(color: const Color(0xFF23262F))
                        : SonaraArtworkBox(
                            artworkUrl: items[2]!.artworkUrl,
                            accentHex: items[2]!.accentHex,
                            borderRadius: 0,
                            iconSize: 12,
                          ),
                  ),
                  Expanded(
                    child: items[3] == null
                        ? Container(color: const Color(0xFF23262F))
                        : SonaraArtworkBox(
                            artworkUrl: items[3]!.artworkUrl,
                            accentHex: items[3]!.accentHex,
                            borderRadius: 0,
                            iconSize: 12,
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final settings = ref.watch(sonaraSettingsProvider);
    final palette = SonaraPalette.resolve(
      preset: settings.colorPreset,
      mode: settings.brightnessMode,
      systemBrightness: MediaQuery.platformBrightnessOf(context),
    );
    final isDark = palette.brightness == Brightness.dark;
    final pageBg = palette.canvas;
    final cardBg = palette.surface;
    final subtleText = palette.textSecondary;
    final inkText = palette.textPrimary;

    final offlineCount = audio.library.where((e) => e.isLocalFile).length;
    final filtered = audio.library.where((t) {
      if (_onlyOffline && !t.isLocalFile) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return t.title.toLowerCase().contains(q) ||
          t.artist.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 168),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SonaraPressable(
                  onTap: _importLocalAudio,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: cardBg,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: alphaColor(Colors.black, isDark ? 0.22 : 0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(Icons.add_rounded, color: inkText, size: 22),
                  ),
                ),
              ],
            ),
            Text(
              'Pustaka',
              style: TextStyle(
                color: inkText,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search_rounded, color: subtleText),
                hintText: 'Judul, artis, atau playlist',
                filled: true,
                fillColor: cardBg,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: palette.border),
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Disematkan
            Text(
              'Disematkan',
              style: TextStyle(
                color: inkText,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: SonaraPressable(
                onTap: () {
                  final favs = audio.library
                      .where((t) => audio.favoriteIds.contains(t.id))
                      .toList();
                  if (favs.isNotEmpty) {
                    notifier.playTrack(favs.first);
                    showNowPlayingSheet(context);
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color:
                                alphaColor(Colors.black, isDark ? 0.22 : 0.045),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.favorite_rounded,
                        size: 46,
                        color: inkText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Favorit kamu',
                      style: TextStyle(
                        color: inkText,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Playlist · ${audio.favoriteIds.length} lagu',
                      style: TextStyle(color: subtleText, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Grouped Library Card
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: alphaColor(Colors.black, isDark ? 0.22 : 0.045),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
                    leading: _collage2x2(audio.library),
                    title: Text(
                      'Lagu kamu',
                      style: TextStyle(
                        color: inkText,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    subtitle: Text(
                      '${audio.library.length} lagu',
                      style: TextStyle(color: subtleText, fontSize: 12.5),
                    ),
                    trailing: GestureDetector(
                      onTap: () {
                        setState(() => _onlyOffline = false);
                        if (audio.library.isNotEmpty) {
                          notifier.playTrack(audio.library.first);
                          showNowPlayingSheet(context);
                        }
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white : const Color(0xFF111318),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: isDark ? Colors.white10 : const Color(0xFFECEEF2),
                  ),
                  ListTile(
                    onTap: () => setState(() => _onlyOffline = !_onlyOffline),
                    leading: Icon(Icons.smartphone_rounded, color: inkText),
                    title: Text(
                      'Tanpa internet',
                      style: TextStyle(
                        color: inkText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      offlineCount > 0
                          ? '$offlineCount file MP3/FLAC di ponsel'
                          : 'Unduhan dan file di ponsel',
                      style: TextStyle(color: subtleText, fontSize: 12.5),
                    ),
                    trailing: Icon(
                      _onlyOffline
                          ? Icons.check_circle_rounded
                          : Icons.chevron_right_rounded,
                      color: _onlyOffline
                          ? const Color(0xFFFF7A1A)
                          : subtleText,
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: isDark ? Colors.white10 : const Color(0xFFECEEF2),
                  ),
                  ListTile(
                    onTap: _importLocalAudio,
                    leading: Icon(Icons.audio_file_rounded, color: inkText),
                    title: Text(
                      'Impor MP3 / FLAC lokal',
                      style: TextStyle(
                        color: inkText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Putar musik langsung dari penyimpanan',
                      style: TextStyle(color: subtleText, fontSize: 12.5),
                    ),
                    trailing: Icon(Icons.chevron_right_rounded, color: subtleText),
                  ),
                ],
              ),
              ),
            ),
            const SizedBox(height: 22),

            Text(
              _onlyOffline ? 'File tanpa internet' : 'Yang kamu simpan',
              style: TextStyle(
                color: inkText,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                children: filtered.isEmpty
                    ? [
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            _onlyOffline
                                ? 'Belum ada file MP3/FLAC lokal. Tekan + di kanan atas untuk impor.'
                                : 'Tidak ada lagu yang cocok.',
                            style: TextStyle(color: subtleText),
                          ),
                        ),
                      ]
                    : filtered.map((track) {
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          onTap: () {
                            notifier.playTrack(track);
                            showNowPlayingSheet(context);
                          },
                          leading: SizedBox(
                            width: 46,
                            height: 46,
                            child: SonaraArtworkBox(
                              artworkUrl: track.artworkUrl,
                              accentHex: track.accentHex,
                              borderRadius: 11,
                            ),
                          ),
                          title: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: inkText,
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                          subtitle: Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: subtleText, fontSize: 12.5),
                          ),
                          trailing: IconButton(
                            icon: Icon(Icons.tune_rounded, color: subtleText),
                            onPressed: () => showSoundShapeModal(context),
                          ),
                        );
                      }).toList(),
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showNowPlayingSheet(BuildContext context) {
  Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, __, ___) => const NowPlayingSheet(),
      transitionsBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: SonaraMotion.smoothOut,
          reverseCurve: Curves.easeIn,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    ),
  );
}

class NowPlayingSheet extends ConsumerStatefulWidget {
  const NowPlayingSheet({super.key});

  @override
  ConsumerState<NowPlayingSheet> createState() => _NowPlayingSheetState();
}

class _NowPlayingSheetState extends ConsumerState<NowPlayingSheet> {
  bool _showLyricsPortrait = false;
  bool _ambientPomodoro = false;
  bool _rightTabQueue = false; // false = Lirik, true = Berikutnya
  int _pomodoroSeconds = 25 * 60;
  Timer? _pomoTimer;
  bool _pomoRunning = false;
  double _dragDy = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final layout = ref.read(sonaraSettingsProvider).playerLayout;
      _applyOrientationForLayout(layout);
    });
  }

  void _applyOrientationForLayout(String layout) {
    final isHorizontal = layout == 'klasik' || layout == 'kartu_kaca';
    try {
      if (isHorizontal) {
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      } else {
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
        ]);
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      }
    } catch (_) {}
  }

  void _restoreOrientation() {
    try {
      SystemChrome.setPreferredOrientations(const []);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } catch (_) {}
  }

  void _togglePomodoro() {
    if (_pomoRunning) {
      _pomoTimer?.cancel();
      setState(() => _pomoRunning = false);
      return;
    }
    setState(() => _pomoRunning = true);
    _pomoTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_pomodoroSeconds <= 0) {
        _pomoTimer?.cancel();
        setState(() => _pomoRunning = false);
      } else {
        setState(() => _pomodoroSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _pomoTimer?.cancel();
    _restoreOrientation();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _fmtRemaining(Duration pos, Duration dur) {
    final rem = dur - pos;
    if (rem.isNegative) return '-0:00';
    return '-${_fmt(rem)}';
  }

  void _closePlayer() {
    _restoreOrientation();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _showQueueSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14161D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final audio = ref.watch(audioEngineProvider);
          final notifier = ref.read(audioEngineProvider.notifier);
          final scheme = Theme.of(ctx).colorScheme;
          return SafeArea(
            top: false,
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.86,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(top: 10, bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Antrean',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${audio.queue.length} lagu di antrean',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: notifier.clearQueue,
                          child: const Text(
                            'Kosongkan',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: audio.shuffleEnabled
                                  ? alphaColor(scheme.primary, 0.25)
                                  : alphaColor(Colors.white, 0.08),
                              foregroundColor: audio.shuffleEnabled
                                  ? scheme.primary
                                  : Colors.white,
                            ),
                            onPressed: notifier.toggleShuffle,
                            icon: const Icon(Icons.shuffle_rounded, size: 18),
                            label: const Text('Acak'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: audio.repeatOne
                                  ? alphaColor(scheme.primary, 0.25)
                                  : alphaColor(Colors.white, 0.08),
                              foregroundColor: audio.repeatOne
                                  ? scheme.primary
                                  : Colors.white,
                            ),
                            onPressed: notifier.toggleRepeatOne,
                            icon: const Icon(Icons.repeat_rounded, size: 18),
                            label: const Text('Ulangi'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      itemCount: audio.queue.length,
                      itemBuilder: (_, idx) {
                        final t = audio.queue[idx];
                        final isActive = audio.currentTrack?.id == t.id;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          decoration: BoxDecoration(
                            color: isActive
                                ? alphaColor(Colors.white, 0.10)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: ListTile(
                            onTap: () {
                              notifier.playTrack(t);
                              Navigator.pop(ctx);
                            },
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
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight:
                                    isActive ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                            subtitle: Text(
                              '${t.artist} · ${_fmt(t.duration)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            trailing: Text(
                              isActive ? 'Sekarang' : _fmt(t.duration),
                              style: TextStyle(
                                color: isActive
                                    ? scheme.primary
                                    : Colors.white54,
                                fontSize: 12,
                                fontWeight: isActive
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final settings = ref.watch(sonaraSettingsProvider);
    final track = audio.currentTrack;
    final scheme = Theme.of(context).colorScheme;
    final accent = track != null ? Color(track.accentHex) : scheme.primary;
    final size = MediaQuery.of(context).size;
    final isLandscapeViewport = size.width > size.height;
    final useKartuKaca =
        settings.playerLayout == 'kartu_kaca' ||
        (isLandscapeViewport && settings.playerLayout != 'klasik');
    final useHorizontal =
        isLandscapeViewport ||
        settings.playerLayout == 'klasik' ||
        settings.playerLayout == 'kartu_kaca';

    return Scaffold(
      backgroundColor: const Color(0xFF0C0E14),
      body: GestureDetector(
        onVerticalDragUpdate: (d) {
          if (d.delta.dy > 0) {
            _dragDy += d.delta.dy;
          }
        },
        onVerticalDragEnd: (d) {
          if (_dragDy > 80 || (d.primaryVelocity ?? 0) > 600) {
            _dragDy = 0;
            _closePlayer();
          } else {
            _dragDy = 0;
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full-bleed blurred album backdrop (Kabut sampul vs Warna polos)
            _buildFullBleedBackdrop(track, settings, accent),
            SafeArea(
              child: Column(
                children: [
                  // Thin top-center grab handle (tarik dari atas ke bawah untuk tutup, tanpa nav bar)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _closePlayer,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      child: Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: alphaColor(Colors.white, 0.45),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: useHorizontal
                        ? (useKartuKaca
                            ? _buildHorizontalKartuKaca(
                                context, audio, settings, track, accent)
                            : _buildHorizontalKlasik(
                                context, audio, settings, track, accent))
                        : _buildPortraitTegak(
                            context, audio, settings, track, accent),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullBleedBackdrop(
    SonaraTrack? track,
    SonaraSettings settings,
    Color accent,
  ) {
    if (settings.playerBgStyle == 'warna_polos') {
      return const ColoredBox(color: Color(0xFF0D1017));
    }
    final art = track?.artworkUrl;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                    alphaColor(accent, 0.55), const Color(0xFF0F131D)),
                const Color(0xFF0B0E14),
              ],
            ),
          ),
        ),
        if (art != null && art.isNotEmpty)
          ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: settings.glassBlur ? 34 : 10,
              sigmaY: settings.glassBlur ? 34 : 10,
            ),
            child: Opacity(
              opacity: 0.55,
              child: Image.network(
                art,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                alphaColor(Colors.black, 0.22),
                alphaColor(Colors.black, 0.52),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // 1. HORIZONTAL KARTU KACA (3 KOLOM: Kiri Sampul, Tengah Kartu Kaca, Kanan Lirik)
  // --------------------------------------------------------------------------
  Widget _buildHorizontalKartuKaca(
    BuildContext context,
    AudioState audio,
    SonaraSettings settings,
    SonaraTrack? track,
    Color accent,
  ) {
    final notifier = ref.read(audioEngineProvider.notifier);
    final maxSec =
        audio.duration.inSeconds > 0 ? audio.duration.inSeconds.toDouble() : 1.0;
    final posSec = audio.position.inSeconds.toDouble().clamp(0.0, maxSec);
    final isFav = track != null && audio.isFavorite(track.id);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // LEFT COLUMN: Large square rounded album cover
          Expanded(
            flex: 34,
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: AnimatedScale(
                  scale: audio.isPlaying ? 1.0 : 0.96,
                  duration: Duration(
                      milliseconds: settings.smoothAnimations ? 240 : 0),
                  curve: SonaraMotion.smoothOut,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: alphaColor(Colors.black, 0.36),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: SonaraArtworkBox(
                      artworkUrl: track?.artworkUrl,
                      accentHex: track?.accentHex ?? 0xFFFF8C38,
                      borderRadius: 20,
                      fallbackIcon: Icons.album_rounded,
                      iconSize: 72,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // CENTER COLUMN: Frosted translucent glass control card
          Expanded(
            flex: 32,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: settings.glassBlur ? 24 : 0,
                  sigmaY: settings.glassBlur ? 24 : 0,
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  decoration: BoxDecoration(
                    color: alphaColor(Colors.white, 0.18),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: alphaColor(Colors.white, 0.30),
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track?.title ?? 'Pilih Lagu',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  track?.artist ?? '-',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: alphaColor(Colors.white, 0.78),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SonaraMiniEqBars(
                            isPlaying: audio.isPlaying,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                                minWidth: 30, minHeight: 30),
                            onPressed: track != null
                                ? () => notifier.toggleFavorite(track.id)
                                : null,
                            icon: Icon(
                              isFav
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 18,
                              color: isFav ? accent : Colors.white,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                                minWidth: 30, minHeight: 30),
                            onPressed: () => showSoundShapeModal(context),
                            icon: const Icon(
                              Icons.more_horiz_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3.5,
                          thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 5.5),
                          overlayShape: SliderComponentShape.noOverlay,
                        ),
                        child: Slider(
                          value: posSec,
                          max: maxSec,
                          activeColor: accent,
                          inactiveColor: alphaColor(Colors.white, 0.28),
                          onChanged: (v) =>
                              notifier.seek(Duration(seconds: v.round())),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _fmt(audio.position),
                            style: TextStyle(
                              color: alphaColor(Colors.white, 0.78),
                              fontSize: 11,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                          Text(
                            _fmtRemaining(audio.position, audio.duration),
                            style: TextStyle(
                              color: alphaColor(Colors.white, 0.78),
                              fontSize: 11,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            onPressed: notifier.playPrevious,
                            icon: const Icon(Icons.fast_rewind_rounded,
                                color: Colors.white, size: 26),
                          ),
                          IconButton(
                            onPressed: notifier.togglePlayPause,
                            icon: Icon(
                              audio.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          IconButton(
                            onPressed: notifier.playNext,
                            icon: const Icon(Icons.fast_forward_rounded,
                                color: Colors.white, size: 26),
                          ),
                        ],
                      ),
                      if (settings.showVolumeSliderInPlayer) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.volume_down_rounded,
                                size: 16,
                                color: alphaColor(Colors.white, 0.75)),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 3,
                                  thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 5),
                                  overlayShape: SliderComponentShape.noOverlay,
                                ),
                                child: Slider(
                                  value: audio.volume,
                                  activeColor: accent,
                                  inactiveColor: alphaColor(Colors.white, 0.25),
                                  onChanged: notifier.setVolume,
                                ),
                              ),
                            ),
                            Icon(Icons.volume_up_rounded,
                                size: 16,
                                color: alphaColor(Colors.white, 0.75)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // RIGHT COLUMN: Lirik | Berikutnya + AA + lyrics/queue + 5 minimal icons
          Expanded(
            flex: 34,
            child: _buildHorizontalRightColumn(
                context, audio, settings, accent),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // 2. HORIZONTAL KLASIK (2 KOLOM: Kiri Sampul + Kontrol, Kanan Lirik/Berikutnya)
  // --------------------------------------------------------------------------
  Widget _buildHorizontalKlasik(
    BuildContext context,
    AudioState audio,
    SonaraSettings settings,
    SonaraTrack? track,
    Color accent,
  ) {
    final notifier = ref.read(audioEngineProvider.notifier);
    final maxSec =
        audio.duration.inSeconds > 0 ? audio.duration.inSeconds.toDouble() : 1.0;
    final posSec = audio.position.inSeconds.toDouble().clamp(0.0, maxSec);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 14),
      child: Row(
        children: [
          Expanded(
            flex: 46,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: SonaraArtworkBox(
                      artworkUrl: track?.artworkUrl,
                      accentHex: track?.accentHex ?? 0xFFFF8C38,
                      borderRadius: 18,
                      iconSize: 64,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  track?.title ?? 'Pilih Lagu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  track?.artist ?? '-',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: alphaColor(Colors.white, 0.7),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 6),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3.5,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 5.5),
                    overlayShape: SliderComponentShape.noOverlay,
                  ),
                  child: Slider(
                    value: posSec,
                    max: maxSec,
                    activeColor: accent,
                    inactiveColor: alphaColor(Colors.white, 0.25),
                    onChanged: (v) =>
                        notifier.seek(Duration(seconds: v.round())),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_fmt(audio.position),
                        style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                            fontFeatures: [FontFeature.tabularFigures()])),
                    Text(_fmtRemaining(audio.position, audio.duration),
                        style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                            fontFeatures: [FontFeature.tabularFigures()])),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: notifier.toggleShuffle,
                      icon: Icon(Icons.shuffle_rounded,
                          size: 18,
                          color: audio.shuffleEnabled ? accent : Colors.white60),
                    ),
                    IconButton(
                      onPressed: notifier.playPrevious,
                      icon: const Icon(Icons.skip_previous_rounded,
                          color: Colors.white, size: 26),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        shape: const CircleBorder(),
                        padding: const EdgeInsets.all(12),
                        backgroundColor: accent,
                      ),
                      onPressed: notifier.togglePlayPause,
                      child: Icon(
                        audio.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    IconButton(
                      onPressed: notifier.playNext,
                      icon: const Icon(Icons.skip_next_rounded,
                          color: Colors.white, size: 26),
                    ),
                    IconButton(
                      onPressed: notifier.toggleRepeatOne,
                      icon: Icon(Icons.repeat_rounded,
                          size: 18,
                          color: audio.repeatOne ? accent : Colors.white60),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 54,
            child: _buildHorizontalRightColumn(
                context, audio, settings, accent),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalRightColumn(
    BuildContext context,
    AudioState audio,
    SonaraSettings settings,
    Color accent,
  ) {
    final notifier = ref.read(audioEngineProvider.notifier);
    return Column(
      children: [
        // Top segmented pill: Lirik | Berikutnya + AA
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: alphaColor(Colors.black, 0.28),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: alphaColor(Colors.white, 0.16)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _rightTabPill('Lirik', !_rightTabQueue,
                      () => setState(() => _rightTabQueue = false)),
                  _rightTabPill('Berikutnya', _rightTabQueue,
                      () => setState(() => _rightTabQueue = true)),
                ],
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: notifier.cycleLyricsSize,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: alphaColor(Colors.white, 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    'AA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Body: Lyrics or Queue or Pomodoro
        Expanded(
          child: _ambientPomodoro
              ? _buildAmbientPomodoroView(accent)
              : (_rightTabQueue
                  ? ListView.builder(
                      itemCount: audio.queue.length,
                      itemBuilder: (_, i) {
                        final t = audio.queue[i];
                        final active = audio.currentTrack?.id == t.id;
                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 0),
                          onTap: () => notifier.playTrack(t),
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
                          title: Text(
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: active ? accent : Colors.white,
                              fontWeight: active
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(
                            t.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 11),
                          ),
                        );
                      },
                    )
                  : _buildLyricsView(audio, settings, accent, frostedPills: true)),
        ),
        const SizedBox(height: 6),
        // 5 minimal bottom utility icons (matches 1000739519.jpg)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Pomodoro Fokus',
              icon: Icon(
                Icons.dark_mode_outlined,
                size: 19,
                color: _ambientPomodoro ? accent : Colors.white70,
              ),
              onPressed: () =>
                  setState(() => _ambientPomodoro = !_ambientPomodoro),
            ),
            IconButton(
              tooltip: 'Bentuk Suara & EQ',
              icon: const Icon(Icons.headphones_rounded,
                  size: 19, color: Colors.white70),
              onPressed: () => showSoundShapeModal(context),
            ),
            IconButton(
              tooltip: 'Ke Reff',
              icon: const Icon(Icons.bolt_rounded,
                  size: 19, color: Colors.white70),
              onPressed: notifier.jumpToReff,
            ),
            IconButton(
              tooltip: 'Antrean Penuh',
              icon: const Icon(Icons.queue_music_rounded,
                  size: 19, color: Colors.white70),
              onPressed: () => _showQueueSheet(context),
            ),
          ],
        ),
      ],
    );
  }

  Widget _rightTabPill(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF14161D) : Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // 3. PEMUTAR TEGAK (PORTRAIT FULL-SCREEN TANPA NAV BAR, GAYA 1000739129.jpg)
  // --------------------------------------------------------------------------
  Widget _buildPortraitTegak(
    BuildContext context,
    AudioState audio,
    SonaraSettings settings,
    SonaraTrack? track,
    Color accent,
  ) {
    final notifier = ref.read(audioEngineProvider.notifier);
    final maxSec =
        audio.duration.inSeconds > 0 ? audio.duration.inSeconds.toDouble() : 1.0;
    final posSec = audio.position.inSeconds.toDouble().clamp(0.0, maxSec);
    final isFav = track != null && audio.isFavorite(track.id);

    final nextIdx = audio.queue.indexWhere((t) => t.id == track?.id);
    final nextTrack = (nextIdx >= 0 && nextIdx + 1 < audio.queue.length)
        ? audio.queue[nextIdx + 1]
        : (audio.queue.isNotEmpty ? audio.queue.first : null);

    // Current active lyric line for preview below title
    String currentLyricLine = '';
    for (final line in audio.lyrics) {
      if (audio.position >= line.timestamp) currentLyricLine = line.text;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Column(
        children: [
          // Top header: Lagu sekarang + actions pill
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lagu sekarang',
                      style: TextStyle(
                        color: alphaColor(Colors.white, 0.72),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      track?.album ?? 'Sonara',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: alphaColor(Colors.white, 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Mode Fokus Pomodoro',
                      icon: Icon(
                        _ambientPomodoro
                            ? Icons.timer_rounded
                            : Icons.spa_outlined,
                        color: _ambientPomodoro ? accent : Colors.white,
                        size: 19,
                      ),
                      onPressed: () =>
                          setState(() => _ambientPomodoro = !_ambientPomodoro),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Bentuk Suara',
                      icon: const Icon(Icons.tune_rounded,
                          color: Colors.white, size: 19),
                      onPressed: () => showSoundShapeModal(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Center area: Artwork or Lyrics or Pomodoro
          Expanded(
            child: AnimatedSwitcher(
              duration: Duration(
                  milliseconds: settings.smoothAnimations ? 240 : 0),
              child: _ambientPomodoro
                  ? KeyedSubtree(
                      key: const ValueKey('p_ambient'),
                      child: _buildAmbientPomodoroView(accent),
                    )
                  : (_showLyricsPortrait
                      ? KeyedSubtree(
                          key: const ValueKey('p_lyrics'),
                          child: _buildLyricsView(audio, settings, accent),
                        )
                      : KeyedSubtree(
                          key: const ValueKey('p_art'),
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: SonaraArtworkBox(
                                artworkUrl: track?.artworkUrl,
                                accentHex: track?.accentHex ?? 0xFFFF8C38,
                                borderRadius: 20,
                                iconSize: 80,
                              ),
                            ),
                          ),
                        )),
            ),
          ),
          const SizedBox(height: 14),

          // Title, artist, circular heart
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track?.title ?? 'Pilih Lagu',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track?.artist ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: alphaColor(Colors.white, 0.72),
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: alphaColor(Colors.white, 0.12),
                ),
                onPressed: track != null
                    ? () => notifier.toggleFavorite(track.id)
                    : null,
                icon: Icon(
                  isFav
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFav ? accent : Colors.white,
                ),
              ),
            ],
          ),
          if (settings.lyricsOnCover &&
              currentLyricLine.isNotEmpty &&
              !_showLyricsPortrait) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                currentLyricLine,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: alphaColor(Colors.white, 0.85),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),

          // Progress bar + tabular timestamps + quality badge
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: SliderComponentShape.noOverlay,
            ),
            child: Slider(
              value: posSec,
              max: maxSec,
              activeColor: accent,
              inactiveColor: alphaColor(Colors.white, 0.24),
              onChanged: (v) => notifier.seek(Duration(seconds: v.round())),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _fmt(audio.position),
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 11.5,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: alphaColor(Colors.white, 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${settings.audioQuality} · ${settings.audioPrecision}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _fmtRemaining(audio.position, audio.duration),
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 11.5,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Playback controls row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Lirik',
                icon: Icon(
                  Icons.lyrics_outlined,
                  color: _showLyricsPortrait ? accent : Colors.white70,
                ),
                onPressed: () =>
                    setState(() => _showLyricsPortrait = !_showLyricsPortrait),
              ),
              IconButton(
                icon: const Icon(Icons.fast_rewind_rounded,
                    color: Colors.white, size: 32),
                onPressed: notifier.playPrevious,
              ),
              IconButton(
                icon: Icon(
                  audio.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 42,
                ),
                onPressed: notifier.togglePlayPause,
              ),
              IconButton(
                icon: const Icon(Icons.fast_forward_rounded,
                    color: Colors.white, size: 32),
                onPressed: notifier.playNext,
              ),
              IconButton(
                tooltip: 'Equalizer',
                icon: const Icon(Icons.graphic_eq_rounded,
                    color: Colors.white70),
                onPressed: () => showSoundShapeModal(context),
              ),
            ],
          ),

          if (settings.showVolumeSliderInPlayer) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.volume_down_rounded,
                    color: Colors.white60, size: 18),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 5),
                    ),
                    child: Slider(
                      value: audio.volume,
                      activeColor: Colors.white,
                      inactiveColor: alphaColor(Colors.white, 0.24),
                      onChanged: notifier.setVolume,
                    ),
                  ),
                ),
                const Icon(Icons.volume_up_rounded,
                    color: Colors.white60, size: 18),
              ],
            ),
          ],
          const SizedBox(height: 6),

          // Bottom translucent "Setelah ini" bar -> opens Queue (no nav bar)
          GestureDetector(
            onTap: () => _showQueueSheet(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: alphaColor(Colors.white, 0.10),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: alphaColor(Colors.white, 0.14)),
              ),
              child: Row(
                children: [
                  if (nextTrack != null)
                    SizedBox(
                      width: 34,
                      height: 34,
                      child: SonaraArtworkBox(
                        artworkUrl: nextTrack.artworkUrl,
                        accentHex: nextTrack.accentHex,
                        borderRadius: 8,
                        iconSize: 16,
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Setelah ini',
                          style: TextStyle(
                            color: alphaColor(Colors.white, 0.65),
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          nextTrack?.title ?? 'Antrean kosong',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: notifier.toggleShuffle,
                    icon: Icon(
                      Icons.shuffle_rounded,
                      size: 18,
                      color: audio.shuffleEnabled ? accent : Colors.white70,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: notifier.toggleRepeatOne,
                    icon: Icon(
                      Icons.repeat_rounded,
                      size: 18,
                      color: audio.repeatOne ? accent : Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLyricsView(
    AudioState audio,
    SonaraSettings settings,
    Color accent, {
    bool frostedPills = false,
  }) {
    if (audio.loadingLyrics) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    final sizeScale = [0.88, 1.0, 1.15][audio.lyricsSizeIndex.clamp(0, 2)];
    return ListView.separated(
      itemCount: audio.lyrics.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, idx) {
        final line = audio.lyrics[idx];
        final isActive = audio.position >= line.timestamp &&
            (idx == audio.lyrics.length - 1 ||
                audio.position < audio.lyrics[idx + 1].timestamp);
        final align = settings.dualSideDuet && line.isSecondSinger
            ? TextAlign.right
            : (settings.lyricsAlign == 'tengah'
                ? TextAlign.center
                : settings.lyricsAlign == 'kanan'
                    ? TextAlign.right
                    : TextAlign.left);

        final usePill = frostedPills || settings.lyricsStyle == 'chat';
        return GestureDetector(
          onTap: settings.lyricsTapToSeek
              ? () => ref.read(audioEngineProvider.notifier).seek(line.timestamp)
              : null,
          child: Container(
            padding: usePill
                ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                : EdgeInsets.zero,
            decoration: usePill
                ? BoxDecoration(
                    color: isActive
                        ? alphaColor(Colors.white, 0.22)
                        : alphaColor(Colors.white, 0.09),
                    borderRadius: BorderRadius.circular(14),
                  )
                : null,
            child: Text(
              line.text,
              textAlign: align,
              style: TextStyle(
                fontSize: (isActive ? 16.5 : 13.5) * sizeScale,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? Colors.white
                    : (settings.dimOtherLines
                        ? alphaColor(Colors.white, 0.45)
                        : alphaColor(Colors.white, 0.8)),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAmbientPomodoroView(Color accent) {
    final mins = (_pomodoroSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_pomodoroSeconds % 60).toString().padLeft(2, '0');
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '$mins:$secs',
          style: TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.w700,
            color: accent,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: accent),
              onPressed: _togglePomodoro,
              icon: Icon(_pomoRunning
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded),
              label: Text(_pomoRunning ? 'Jeda' : 'Mulai 25m'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () {
                _pomoTimer?.cancel();
                setState(() {
                  _pomoRunning = false;
                  _pomodoroSeconds = 25 * 60;
                });
              },
              child: const Text('Reset'),
            ),
          ],
        ),
      ],
    );
  }
}

void showSoundShapeModal(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _SoundShapeSheet(),
  );
}

class _SoundShapeSheet extends ConsumerWidget {
  const _SoundShapeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder: (_, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bentuk Suara & Mixer Ambient',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              FilterChip(
                label: const Text('Dengar Asli (A/B)'),
                selected: audio.bypassOriginal,
                onSelected: (v) =>
                    notifier.updateSoundControls(bypassOriginal: v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: soundPresets
                .map(
                  (p) => ChoiceChip(
                    label: Text(p),
                    selected: audio.soundPreset == p,
                    onSelected: (_) => notifier.selectPreset(p),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          Text('Pad 2D (Hangat ↔ Terang • Dekat ↔ Lapang)',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          GestureDetector(
            onPanUpdate: (d) {
              const box = 180.0;
              final nx = ((d.localPosition.dx / box) * 2 - 1).clamp(-1.0, 1.0);
              final ny = ((d.localPosition.dy / box) * 2 - 1).clamp(-1.0, 1.0);
              notifier.updateSoundControls(padWarmBright: nx, padNearWide: ny);
            },
            child: Container(
              height: 160,
              decoration: BoxDecoration(
                color: alphaColor(scheme.primary, 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.primary),
              ),
              child: Stack(
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                        padding: EdgeInsets.all(8), child: Text('Hangat')),
                  ),
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                        padding: EdgeInsets.all(8), child: Text('Terang')),
                  ),
                  const Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                        padding: EdgeInsets.all(6), child: Text('Lapang')),
                  ),
                  const Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                        padding: EdgeInsets.all(6), child: Text('Dekat')),
                  ),
                  Align(
                    alignment: Alignment(audio.padWarmBright, audio.padNearWide),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _sliderRow(
            context,
            'Bass (${audio.bassDb.toStringAsFixed(1)} dB)',
            audio.bassDb,
            -6,
            6,
            (v) => notifier.updateSoundControls(bassDb: v),
          ),
          _sliderRow(
            context,
            'Ruang / Gema (${(audio.roomReverb * 100).round()}%)',
            audio.roomReverb,
            0,
            1,
            (v) => notifier.updateSoundControls(roomReverb: v),
          ),
          _sliderRow(
            context,
            'Kecepatan Putar (${audio.speedRate.toStringAsFixed(2)}x)',
            audio.speedRate,
            0.5,
            2.0,
            (v) => notifier.updateSoundControls(speedRate: v),
          ),
          Wrap(
            spacing: 6,
            children: [0.75, 1.0, 1.25, 1.5, 2.0].map((sp) {
              final active = (audio.speedRate - sp).abs() < 0.02;
              return ChoiceChip(
                label: Text('${sp}x'),
                selected: active,
                onSelected: (_) => notifier.updateSoundControls(speedRate: sp),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Text('AutoEQ Profil Perangkat',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: ['Datar', 'TWS', 'IEM', 'Over-Ear', 'Speaker'].map((prof) {
              return ChoiceChip(
                label: Text(prof),
                selected: audio.autoEqProfile == prof,
                onSelected: (_) => notifier.updateSoundControls(autoEqProfile: prof),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          _sliderRow(
            context,
            'Preamp (${audio.preampDb >= 0 ? "+" : ""}${audio.preampDb.toStringAsFixed(1)} dB)',
            audio.preampDb,
            -6,
            6,
            (v) => notifier.updateSoundControls(preampDb: v),
          ),
          _sliderRow(
            context,
            'Vokal Sing (${(audio.vocalLevel * 100).round()}%)',
            audio.vocalLevel,
            0.15,
            1.0,
            (v) => notifier.updateSoundControls(vocalLevel: v),
          ),
          const SizedBox(height: 12),
          Text('Equalizer 10-Band (31 Hz - 16 kHz)',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          SizedBox(
            height: 120,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(audio.eqBands.length, (i) {
                const labels = ['31', '62', '125', '250', '500', '1k', '2k', '4k', '8k', '16k'];
                return Column(
                  children: [
                    Expanded(
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: Slider(
                          value: audio.eqBands[i].clamp(-6.0, 6.0),
                          min: -6,
                          max: 6,
                          onChanged: (v) {
                            final next = List<double>.from(audio.eqBands);
                            next[i] = v;
                            notifier.updateSoundControls(eqBands: next);
                          },
                        ),
                      ),
                    ),
                    Text(labels[i], style: const TextStyle(fontSize: 9)),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sliderRow(
    BuildContext context,
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
