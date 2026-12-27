import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/services/streak_provider.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../desktop/desktop_experience.dart' show SonaraArtworkBox;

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
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFF7A1A),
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
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF169E74),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF0E1015) : const Color(0xFFF3F4F7);
    final cardBg = isDark ? const Color(0xFF181B22) : Colors.white;
    final subtleText = isDark ? Colors.white60 : const Color(0xFF6B7280);
    final inkText = isDark ? Colors.white : const Color(0xFF111318);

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
              'Beranda',
              style: TextStyle(
                color: inkText,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.6,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF0E1015) : const Color(0xFFF3F4F7);
    final cardBg = isDark ? const Color(0xFF181B22) : Colors.white;
    final subtleText = isDark ? Colors.white60 : const Color(0xFF6B7280);
    final inkText = isDark ? Colors.white : const Color(0xFF111318);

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
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search_rounded, color: subtleText),
                hintText: 'Judul, artis, atau playlist',
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF1E222B)
                    : const Color(0xFFE5E7EB),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide.none,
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
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const NowPlayingSheet(),
  );
}

class NowPlayingSheet extends ConsumerStatefulWidget {
  const NowPlayingSheet({super.key});

  @override
  ConsumerState<NowPlayingSheet> createState() => _NowPlayingSheetState();
}

class _NowPlayingSheetState extends ConsumerState<NowPlayingSheet> {
  bool _showLyrics = false;
  bool _ambientMode = false;
  int _pomodoroSeconds = 25 * 60;
  Timer? _pomoTimer;
  bool _pomoRunning = false;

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
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final settings = ref.watch(sonaraSettingsProvider);
    final track = audio.currentTrack;
    final scheme = Theme.of(context).colorScheme;
    final accent = track != null ? Color(track.accentHex) : scheme.primary;

    final maxSec =
        audio.duration.inSeconds > 0 ? audio.duration.inSeconds.toDouble() : 1.0;
    final posSec = audio.position.inSeconds.toDouble().clamp(0.0, maxSec);

    final scaffoldBg = Theme.of(context).scaffoldBackgroundColor;
    final topGlowColor = Color.alphaBlend(
      alphaColor(
        accent,
        settings.coverGlow == SonaraCoverGlow.full ? 0.32 : 0.16,
      ),
      scaffoldBg,
    );

    return Container(
      height: MediaQuery.of(context).size.height * 0.94,
      decoration: BoxDecoration(
        color: scaffoldBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        gradient: settings.coverGlow != SonaraCoverGlow.off
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [topGlowColor, scaffoldBg],
                stops: const [0.0, 0.65],
              )
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: alphaColor(scheme.onSurface, 0.25),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Text(
                    _ambientMode
                        ? 'Mode Ambient & Pomodoro'
                        : (track?.album ?? 'Sonara Player'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Mode Ambient & Pomodoro',
                  icon: Icon(
                    _ambientMode ? Icons.timer_rounded : Icons.spa_outlined,
                    color: _ambientMode ? accent : null,
                  ),
                  onPressed: () => setState(() => _ambientMode = !_ambientMode),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: settings.smoothAnimations ? 240 : 0),
                switchInCurve: SonaraMotion.smoothOut,
                switchOutCurve: Curves.easeIn,
                child: _ambientMode
                    ? KeyedSubtree(
                        key: const ValueKey('mob_ambient'),
                        child: _buildAmbientPomodoroView(accent),
                      )
                    : (_showLyrics
                        ? KeyedSubtree(
                            key: const ValueKey('mob_lyrics'),
                            child: _buildLyricsView(audio, settings, accent),
                          )
                        : KeyedSubtree(
                            key: const ValueKey('mob_art'),
                            child: _buildArtworkView(
                                track, audio.isPlaying, settings, accent),
                          )),
              ),
            ),
            const SizedBox(height: 12),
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
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        track?.artist ?? '-',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (settings.showReffMarker)
                  FilledButton.tonal(
                    onPressed: () =>
                        ref.read(audioEngineProvider.notifier).jumpToReff(),
                    child: const Text('Ke Reff'),
                  ),
              ],
            ),
            Slider(
              value: posSec,
              max: maxSec,
              activeColor: accent,
              onChanged: (v) => ref
                  .read(audioEngineProvider.notifier)
                  .seek(Duration(seconds: v.round())),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_fmt(audio.position),
                    style: Theme.of(context).textTheme.bodySmall),
                Text('Preset: ${audio.soundPreset}',
                    style: Theme.of(context).textTheme.bodySmall),
                Text(_fmt(audio.duration),
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  tooltip: 'Lirik Tersinkronisasi',
                  icon: Icon(
                    Icons.lyrics_rounded,
                    color: _showLyrics ? accent : null,
                  ),
                  onPressed: () => setState(() => _showLyrics = !_showLyrics),
                ),
                IconButton(
                  icon: const Icon(Icons.replay_10_rounded, size: 30),
                  onPressed: () {
                    final back = audio.position - const Duration(seconds: 10);
                    ref.read(audioEngineProvider.notifier).seek(
                          back.isNegative ? Duration.zero : back,
                        );
                  },
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(18),
                    backgroundColor: accent,
                  ),
                  onPressed: () =>
                      ref.read(audioEngineProvider.notifier).togglePlayPause(),
                  child: Icon(
                    audio.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 34,
                    color: Colors.white,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.forward_10_rounded, size: 30),
                  onPressed: () => ref
                      .read(audioEngineProvider.notifier)
                      .seek(audio.position + const Duration(seconds: 10)),
                ),
                IconButton(
                  tooltip: 'Bentuk Suara & EQ',
                  icon: const Icon(Icons.tune_rounded),
                  onPressed: () => showSoundShapeModal(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArtworkView(
    SonaraTrack? track,
    bool isPlaying,
    SonaraSettings settings,
    Color accent,
  ) {
    return Center(
      child: AnimatedScale(
        scale: isPlaying ? 1.0 : 0.94,
        duration: Duration(milliseconds: settings.smoothAnimations ? 280 : 80),
        curve: SonaraMotion.smoothOut,
        child: Container(
          width: 272,
          height: 272,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: alphaColor(accent, isPlaying ? 0.36 : 0.18),
                blurRadius: isPlaying ? 34 : 18,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: SonaraArtworkBox(
            artworkUrl: track?.artworkUrl,
            accentHex: track?.accentHex ?? 0xFFE65100,
            borderRadius: 26,
            fallbackIcon: Icons.graphic_eq_rounded,
            iconSize: 88,
          ),
        ),
      ),
    );
  }

  Widget _buildLyricsView(
    AudioState audio,
    SonaraSettings settings,
    Color accent,
  ) {
    if (audio.loadingLyrics) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView.separated(
      itemCount: audio.lyrics.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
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

        return GestureDetector(
          onTap: () => ref.read(audioEngineProvider.notifier).seek(line.timestamp),
          child: Container(
            padding: settings.lyricsStyle == 'chat'
                ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
                : EdgeInsets.zero,
            decoration: settings.lyricsStyle == 'chat'
                ? BoxDecoration(
                    color: isActive
                        ? alphaColor(accent, 0.18)
                        : Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                  )
                : null,
            child: Text(
              line.text,
              textAlign: align,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: isActive ? 21 : 17,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                    color: isActive
                        ? Theme.of(context).colorScheme.onSurface
                        : (settings.dimOtherLines
                            ? alphaColor(
                                Theme.of(context).colorScheme.onSurface, 0.38)
                            : Theme.of(context).colorScheme.onSurface),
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
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontSize: 56, color: accent),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: _togglePomodoro,
              icon: Icon(_pomoRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
              label: Text(_pomoRunning ? 'Jeda Fokus' : 'Mulai Pomodoro 25m'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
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
