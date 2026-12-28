import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/audio_engine_service.dart';
import '../../core/services/streak_provider.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../../core/theme/sonara_ui.dart';
import '../desktop/desktop_experience.dart' show SonaraArtworkBox;
import '../studio/studio_screen.dart';
import 'now_playing_sheet.dart';
import 'search_screen.dart';

export 'now_playing_sheet.dart';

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

  String _timeContextTitle() {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 11) return 'Putaran Pagi';
    if (h >= 11 && h < 15) return 'Teman Siang';
    if (h >= 15 && h < 19) return 'Suasana Sore';
    return 'Malam Tenang';
  }

  String _hourLabel() {
    final h = DateTime.now().hour.toString().padLeft(2, '0');
    return 'Sekitar pukul $h.00';
  }

  Widget _collage2x2(List<SonaraTrack> tracks, {double size = 56}) {
    final items = List.generate(
      4,
      (i) => tracks.isNotEmpty ? tracks[i % tracks.length] : null,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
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
    final c = SonaraColors.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: c.hairline,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: alphaColor(const Color(0xFFFF7A1A), 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.local_fire_department_rounded,
                      color: Color(0xFFFF7A1A),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Streak & Heal Bulanan',
                      style: SonaraType.section(c.ink),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Putar minimal satu lagu tiap hari supaya streak tetap jalan. Kalau sempat bolong, kamu punya 5 jatah Heal setiap bulan untuk menyambung lagi.',
                style: SonaraType.rowSub(c.sub).copyWith(height: 1.45),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.fill,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${streak.streakDays} hari',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFFF7A1A),
                              fontFeatures: SonaraType.tabular,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text('Beruntun aktif', style: SonaraType.rowSub(c.sub)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.fill,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${streak.healsRemaining} / 5',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF169E74),
                              fontFeatures: SonaraType.tabular,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text('Sisa Heal bulan ini', style: SonaraType.rowSub(c.sub)),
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
                  icon: const Icon(Icons.healing_rounded, size: 18),
                  label: Text(
                    streak.canHeal
                        ? 'Pulihkan Streak Sekarang'
                        : (streak.litToday
                            ? 'Hari Ini Sudah Tercatat'
                            : 'Belum Perlu Heal'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTrackActionsSheet(
    BuildContext context,
    SonaraTrack track,
    AudioState audio,
    AudioEngineNotifier notifier,
  ) {
    final c = SonaraColors.of(context);
    final isFav = audio.isFavorite(track.id);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: c.hairline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Row(
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: SonaraArtworkBox(
                      artworkUrl: track.artworkUrl,
                      accentHex: track.accentHex,
                      borderRadius: 11,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SonaraType.rowTitle(c.ink),
                        ),
                        Text(
                          '${track.artist} · ${track.album}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SonaraType.rowSub(c.sub),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: c.hairline),
              ListTile(
                leading: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: isFav ? c.accent : c.ink,
                ),
                title: Text(isFav ? 'Hapus dari Favorit' : 'Simpan ke Favorit'),
                onTap: () {
                  notifier.toggleFavorite(track.id);
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: Icon(Icons.bolt_rounded, color: c.ink),
                title: const Text('Putar langsung dari Reff'),
                onTap: () {
                  Navigator.pop(ctx);
                  notifier.playTrack(track);
                  notifier.jumpToReff();
                  showNowPlayingSheet(context);
                },
              ),
              ListTile(
                leading: Icon(Icons.tune_rounded, color: c.ink),
                title: const Text('Bentuk Suara & Equalizer'),
                onTap: () {
                  Navigator.pop(ctx);
                  showSoundShapeModal(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openLinkImportDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Impor Tautan Spotify / YT Music'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'https://open.spotify.com/... atau music.youtube.com/...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Impor'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (raw == null || raw.isEmpty || !context.mounted) return;

    final notifier = ref.read(audioEngineProvider.notifier);
    final isSpotify = raw.toLowerCase().contains('spotify.com');
    final res = isSpotify
        ? await notifier.importSpotifyCollection(raw)
        : await notifier.importYoutubeMusicCollection(raw);
    if (!context.mounted) return;
    if (res != null && res.tracks.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${res.tracks.length} lagu dari "${res.collectionTitle}" ditambahkan ke Pustaka.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tautan tidak bisa diimpor. Pastikan playlist bersifat publik.'),
        ),
      );
    }
  }

  Future<void> _pickLocalFile(BuildContext context) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.audio,
      );
      if (files.isEmpty || !context.mounted) return;
      final notifier = ref.read(audioEngineProvider.notifier);
      int added = 0;
      for (final f in files) {
        if (f.path != null && f.path!.isNotEmpty) {
          await notifier.addLocalTrack(f.path!, f.name);
          added++;
        }
      }
      if (added > 0 && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$added file audio lokal ditambahkan.')),
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final settings = ref.watch(sonaraSettingsProvider);
    final streak = ref.watch(streakProvider);
    final c = SonaraColors.of(context);

    final heroTrack = audio.currentTrack ??
        (audio.library.isNotEmpty ? audio.library.first : null);
    final glowColor = heroTrack != null ? Color(heroTrack.accentHex) : c.accent;

    final sortedTracks = _tasteMode == 'Akrab'
        ? ([...audio.library]
          ..sort((a, b) => b.playCount.compareTo(a.playCount)))
        : _tasteMode == 'Baru'
            ? ([...audio.library]
              ..sort((a, b) => a.playCount.compareTo(b.playCount)))
            : audio.library;

    final artistSummary = audio.library.length >= 2
        ? '${audio.library[0].artist}, ${audio.library[1].artist}, dan lainnya'
        : (audio.library.isNotEmpty
            ? audio.library.first.artist
            : 'Koleksi pribadimu siap diputar');

    final tasteSubtitle = _tasteMode == 'Akrab'
        ? 'Yang paling sering menemani harimu'
        : _tasteMode == 'Baru'
            ? 'Jarang tersentuh di pustakamu'
            : 'Perpaduan lagu akrab dan segar';

    return SonaraPage(
      title: 'Beranda',
      eyebrow: _formattedDate(),
      glow: settings.dynamicCoverInMusic ? glowColor : c.accent,
      onRefresh: notifier.refreshPopularCatalog,
      actions: [
        SonaraCircleButton(
          icon: Icons.search_rounded,
          tooltip: 'Cari lagu',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SearchScreen()),
          ),
        ),
        SonaraPressable(
          onTap: () {
            HapticFeedback.lightImpact();
            notifier.toggleShuffle();
            notifier.playNext();
            showNowPlayingSheet(context);
          },
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: c.fill,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: c.hairline, width: 0.8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shuffle_rounded, size: 17, color: c.ink),
                const SizedBox(width: 6),
                Text(
                  'Acak',
                  style: TextStyle(
                    color: c.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      children: [
        const SizedBox(height: 14),

        // 1. iOS 27 Editorial Hero Stage + Embedded Translucent Streak Capsule
        _buildEditorialHeroStage(
          context: context,
          c: c,
          audio: audio,
          notifier: notifier,
          streak: streak,
          heroTrack: heroTrack,
          heroAccent: glowColor,
          artistSummary: artistSummary,
        ),

        // Honest Zero-Dummy Empty State with 3 Real Actions
        if (audio.library.isEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: c.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pustaka masih kosong',
                  style: TextStyle(
                    color: c.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Mulai dari musik pilihanmu sendiri. Cari lagu online, impor playlist Spotify atau YouTube Music, atau masukkan file audio lokal.',
                  style: TextStyle(
                    color: c.sub,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SearchScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.search_rounded, size: 18),
                      label: const Text('Cari Lagu Online'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _openLinkImportDialog(context),
                      icon: const Icon(Icons.link_rounded, size: 18),
                      label: const Text('Impor Spotify / YT Music'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _pickLocalFile(context),
                      icon: const Icon(Icons.folder_open_rounded, size: 18),
                      label: const Text('Tambah File Lokal'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        // 2. Horizontal Quick-Play Shelf ("Putar Cepat")
        if (audio.library.isNotEmpty) ...[
          SonaraSectionHeader(
            title: 'Putar Cepat',
            caption: 'Ketuk sampul untuk langsung dengar',
            onTap: () {
              notifier.playTrack(audio.library.first);
              showNowPlayingSheet(context);
            },
          ),
          SizedBox(
            height: 204,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              physics: const BouncingScrollPhysics(),
              itemCount: audio.library.take(8).length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, idx) {
                final track = audio.library[idx];
                final isCurrent = audio.currentTrack?.id == track.id;
                return SizedBox(
                  width: 152,
                  child: SonaraPressable(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      notifier.playTrack(track);
                      showNowPlayingSheet(context);
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            Container(
                              width: 152,
                              height: 152,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: alphaColor(
                                      Colors.black,
                                      c.isDark ? 0.26 : 0.08,
                                    ),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: SonaraArtworkBox(
                                artworkUrl: track.artworkUrl,
                                accentHex: track.accentHex,
                                borderRadius: 12,
                                iconSize: 36,
                              ),
                            ),
                            if (isCurrent)
                              Positioned(
                                right: 8,
                                bottom: 8,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: alphaColor(Colors.black, 0.62),
                                    shape: BoxShape.circle,
                                  ),
                                  child: SonaraMiniEqBars(
                                    isPlaying: audio.isPlaying,
                                    color: Colors.white,
                                    size: 13,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isCurrent ? c.accent : c.ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.15,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: c.sub,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        // 3. Selera Kamu (Segmented Mode + Editorial Song List)
        SonaraSectionHeader(
          title: 'Selera kamu',
          caption: 'Berdasarkan riwayat putar di Sonara',
        ),
        SonaraSegmented<String>(
          segments: const [
            ('Akrab', 'Akrab'),
            ('Campur', 'Campur'),
            ('Baru', 'Baru'),
          ],
          value: _tasteMode,
          onChanged: (v) => setState(() => _tasteMode = v),
        ),
        const SizedBox(height: 14),

        // Borderless Apple Music editorial mix header & track list
        Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                if (sortedTracks.isNotEmpty) {
                  HapticFeedback.lightImpact();
                  notifier.playTrack(sortedTracks.first);
                  showNowPlayingSheet(context);
                }
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 6, 0, 12),
                child: Row(
                  children: [
                    _collage2x2(sortedTracks, size: 54),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tasteSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SonaraType.rowTitle(c.ink),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${sortedTracks.length} lagu · Mode $_tasteMode',
                            style: SonaraType.rowSub(c.sub).copyWith(
                              fontFeatures: SonaraType.tabular,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: alphaColor(c.accent, 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        color: c.accent,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (sortedTracks.isNotEmpty)
              Divider(height: 1, thickness: 0.6, color: c.hairline),
            ...List.generate(sortedTracks.take(10).length, (i) {
              final track = sortedTracks[i];
              final isLast = i == sortedTracks.take(10).length - 1;
              return _SonaraTrackRow(
                track: track,
                isActive: audio.currentTrack?.id == track.id,
                isPlaying: audio.isPlaying,
                swipeEnabled: settings.swipeSongInList,
                showDivider: !isLast,
                leftPadding: 0,
                onTap: () {
                  notifier.playTrack(track);
                  showNowPlayingSheet(context);
                },
                onMore: () =>
                    _showTrackActionsSheet(context, track, audio, notifier),
              );
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildEditorialHeroStage({
    required BuildContext context,
    required SonaraColors c,
    required AudioState audio,
    required AudioEngineNotifier notifier,
    required StreakState streak,
    required SonaraTrack? heroTrack,
    required Color heroAccent,
    required String artistSummary,
  }) {
    final isPlayingHero =
        audio.isPlaying && audio.currentTrack?.id == heroTrack?.id;

    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(
                alphaColor(heroAccent, 0.72),
                const Color(0xFF171924),
              ),
              const Color(0xFF11131B),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Softly diffused full-bleed album photography backdrop
            if (heroTrack?.artworkUrl != null &&
                heroTrack!.artworkUrl!.isNotEmpty)
              Positioned.fill(
                child: Opacity(
                  opacity: 0.56,
                  child: Image.network(
                    heroTrack.artworkUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            // Editorial gradient scrim (keeps text >= 4.5:1 WCAG contrast)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      alphaColor(Colors.black, 0.14),
                      alphaColor(Colors.black, 0.48),
                      alphaColor(const Color(0xFF0E1017), 0.90),
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
              child: Column(
                children: [
                  // Time context capsule
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: alphaColor(Colors.black, 0.36),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: alphaColor(Colors.white, 0.16),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      '${_hourLabel()} · ${audio.library.length} lagu',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: SonaraType.tabular,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _timeContextTitle(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.7,
                      height: 1.08,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    artistSummary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: alphaColor(Colors.white, 0.78),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // iOS 27 Trio Action Cluster: Campur Lagu | Play | Dengar Bersama
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Tooltip(
                        message: 'Campur Lagu (AutoMix)',
                        child: SonaraPressable(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const MixLabSheet(),
                            ),
                          ),
                          pressScale: 0.92,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: alphaColor(Colors.white, 0.16),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: alphaColor(Colors.white, 0.22),
                                width: 0.8,
                              ),
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      Tooltip(
                        message: isPlayingHero ? 'Buka Pemutar' : 'Putar Sekarang',
                        child: SonaraPressable(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            if (heroTrack != null && !isPlayingHero) {
                              notifier.playTrack(heroTrack);
                            }
                            showNowPlayingSheet(context);
                          },
                          pressScale: 0.93,
                          child: Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: alphaColor(Colors.black, 0.30),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Icon(
                              isPlayingHero
                                  ? Icons.graphic_eq_rounded
                                  : Icons.play_arrow_rounded,
                              color: const Color(0xFF111318),
                              size: 30,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      Tooltip(
                        message: 'Dengar Bersama',
                        child: SonaraPressable(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ListenTogetherSheet(),
                            ),
                          ),
                          pressScale: 0.92,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: alphaColor(Colors.white, 0.16),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: alphaColor(Colors.white, 0.22),
                                width: 0.8,
                              ),
                            ),
                            child: const Icon(
                              Icons.groups_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Embedded Frosted Glass Streak & Heal Strip
                  SonaraPressable(
                    onTap: () => _showStreakHealSheet(context, streak),
                    pressScale: 0.98,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: alphaColor(Colors.white, 0.13),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: alphaColor(Colors.white, 0.18),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: alphaColor(
                                    streak.litToday
                                        ? const Color(0xFFFF7A1A)
                                        : Colors.white,
                                    0.18,
                                  ),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 21,
                                  color: streak.litToday
                                      ? const Color(0xFFFF9547)
                                      : (streak.canHeal
                                          ? const Color(0xFFFBBF24)
                                          : Colors.white70),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          '${streak.streakDays} hari beruntun',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            fontFeatures: SonaraType.tabular,
                                          ),
                                        ),
                                        const SizedBox(width: 7),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: alphaColor(Colors.black, 0.28),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            'Heal ${streak.healsRemaining}/5',
                                            style: const TextStyle(
                                              color: Color(0xFFFFB273),
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: SonaraType.tabular,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      streak.canHeal
                                          ? 'Streak sempat terputus, ketuk untuk pulihkan'
                                          : (streak.litToday
                                              ? 'Hari ini tercatat, lanjut lagi besok'
                                              : 'Putar satu lagu untuk menyalakan hari ini'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: alphaColor(Colors.white, 0.72),
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (streak.canHeal)
                                TextButton(
                                  style: TextButton.styleFrom(
                                    backgroundColor: const Color(0xFFFF7A1A),
                                    foregroundColor: Colors.white,
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                    ),
                                  ),
                                  onPressed: () async {
                                    final ok = await ref
                                        .read(streakProvider.notifier)
                                        .healStreak();
                                    if (ok && context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Streak berhasil dipulihkan',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: const Text(
                                    'Heal',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                )
                              else
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: alphaColor(Colors.white, 0.65),
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                      ),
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
}

class _SonaraTrackRow extends StatelessWidget {
  final SonaraTrack track;
  final bool isActive;
  final bool isPlaying;
  final bool swipeEnabled;
  final bool showDivider;
  final double leftPadding;
  final VoidCallback onTap;
  final VoidCallback onMore;

  const _SonaraTrackRow({
    required this.track,
    required this.isActive,
    required this.isPlaying,
    required this.swipeEnabled,
    required this.showDivider,
    this.leftPadding = 14,
    required this.onTap,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);

    Widget tile = InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: EdgeInsets.only(left: leftPadding),
        child: Row(
          children: [
            SizedBox(
              width: 46,
              height: 46,
              child: SonaraArtworkBox(
                artworkUrl: track.artworkUrl,
                accentHex: track.accentHex,
                borderRadius: 8,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(0, 11, 4, 11),
                decoration: BoxDecoration(
                  border: showDivider
                      ? Border(
                          bottom: BorderSide(color: c.hairline, width: 0.6),
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SonaraType.rowTitle(
                              isActive ? c.accent : c.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${track.artist} · ${track.album}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SonaraType.rowSub(c.sub),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isActive)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: SonaraMiniEqBars(
                          isPlaying: isPlaying,
                          color: c.accent,
                          size: 15,
                        ),
                      ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Opsi lagu',
                      onPressed: onMore,
                      icon: Icon(
                        Icons.more_horiz_rounded,
                        color: c.sub,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!swipeEnabled) return tile;

    return Dismissible(
      key: ValueKey('swipe_row_${track.id}'),
      confirmDismiss: (dir) async {
        HapticFeedback.lightImpact();
        onTap();
        return false;
      },
      background: Container(
        color: alphaColor(c.accent, 0.16),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 18),
        child: Icon(Icons.play_arrow_rounded, color: c.accent),
      ),
      secondaryBackground: Container(
        color: alphaColor(c.ink, 0.08),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 18),
        child: Icon(Icons.more_horiz_rounded, color: c.ink),
      ),
      child: tile,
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
  String _filter = 'semua'; // 'semua' | 'favorit' | 'lokal'

  Future<void> _importLocalAudio() async {
    final files = await FilePicker.pickFiles(type: FileType.audio);
    if (files.isEmpty) return;
    for (final f in files) {
      if (f.path != null) {
        await ref
            .read(audioEngineProvider.notifier)
            .addLocalTrack(f.path!, f.name);
      }
    }
  }

  Future<void> _createPlaylistDialog() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Playlist baru'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Nama playlist'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Buat'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      ref.read(audioEngineProvider.notifier).createPlaylist(name);
    }
  }

  Future<void> _importSpotifyDialog() async {
    final ctrl = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Impor dari Spotify'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tempel tautan lagu, album, atau playlist publik Spotify. Metadata HD diambil dari Spotify dan diputar otomatis lewat jalur YT Music + MV.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                hintText: 'https://open.spotify.com/playlist/...',
                prefixIcon: Icon(Icons.link_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Impor'),
          ),
        ],
      ),
    );
    if (url == null || url.isEmpty || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Mengambil daftar lagu dari Spotify...')),
    );
    final api = ref.read(sonaraSettingsProvider).apiBaseUrl;
    final res = await ref
        .read(audioEngineProvider.notifier)
        .importSpotifyCollection(url, apiBaseUrl: api);
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (res == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tautan Spotify tidak valid atau gagal dimuat.'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${res.tracks.length} lagu dari "${res.collectionTitle}" masuk ke Pustaka',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final settings = ref.watch(sonaraSettingsProvider);
    final c = SonaraColors.of(context);

    final offlineCount = audio.library.where((e) => e.isLocalFile).length;
    final filtered = audio.library.where((t) {
      if (_filter == 'lokal' && !t.isLocalFile) return false;
      if (_filter == 'favorit' && !audio.isFavorite(t.id)) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return t.title.toLowerCase().contains(q) ||
          t.artist.toLowerCase().contains(q) ||
          t.album.toLowerCase().contains(q);
    }).toList();

    final activeTrack = audio.currentTrack;
    final glowColor =
        activeTrack != null ? Color(activeTrack.accentHex) : c.accent;

    return SonaraPage(
      title: 'Pustaka',
      eyebrow: '${audio.library.length} lagu tersimpan',
      glow: settings.dynamicCoverInMusic ? glowColor : c.accent,
      actions: [
        SonaraCircleButton(
          icon: Icons.playlist_add_rounded,
          tooltip: 'Buat playlist',
          onTap: _createPlaylistDialog,
        ),
        SonaraCircleButton(
          icon: Icons.add_rounded,
          tooltip: 'Impor MP3 atau FLAC',
          onTap: _importLocalAudio,
        ),
      ],
      children: [
        const SizedBox(height: 12),

        // Inline frosted search field
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.search_rounded, color: c.sub, size: 20),
            hintText: 'Cari judul, artis, atau album di pustaka',
            hintStyle: TextStyle(color: c.sub, fontSize: 13.5),
            filled: true,
            fillColor: c.fill,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: c.hairline, width: 0.8),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Apple Music-style Library Category List
        SonaraGroup(
          children: [
            SonaraListRow(
              icon: Icons.favorite_rounded,
              iconColor: const Color(0xFFE11D48),
              title: 'Lagu Disukai',
              subtitle: '${audio.favoriteIds.length} lagu favorit',
              onTap: () => setState(
                () => _filter = _filter == 'favorit' ? 'semua' : 'favorit',
              ),
              trailing: _filter == 'favorit'
                  ? Icon(Icons.check_circle_rounded, color: c.accent, size: 20)
                  : null,
            ),
            SonaraListRow(
              icon: Icons.offline_pin_rounded,
              iconColor: const Color(0xFF0D9488),
              title: 'Tersimpan Lokal',
              subtitle: offlineCount > 0
                  ? '$offlineCount file MP3/FLAC di perangkat'
                  : 'Putar tanpa kuota internet',
              onTap: () => setState(
                () => _filter = _filter == 'lokal' ? 'semua' : 'lokal',
              ),
              trailing: _filter == 'lokal'
                  ? Icon(Icons.check_circle_rounded, color: c.accent, size: 20)
                  : null,
            ),
            SonaraListRow(
              icon: Icons.tune_rounded,
              iconColor: c.accent,
              title: 'Studio Campur Lagu',
              subtitle: 'Transisi AutoMix & sinkronisasi BPM',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const MixLabSheet()),
              ),
            ),
            SonaraListRow(
              icon: Icons.link_rounded,
              iconColor: const Color(0xFF1DB954),
              title: 'Impor Spotify / YT Music',
              subtitle: 'Tempel tautan playlist, album, atau lagu publik',
              onTap: _importSpotifyDialog,
            ),
            SonaraListRow(
              icon: Icons.folder_open_rounded,
              iconColor: const Color(0xFF4F46E5),
              title: 'Impor Audio Lokal',
              subtitle: 'Tambahkan MP3, WAV, atau FLAC dari memori',
              divider: false,
              onTap: _importLocalAudio,
            ),
          ],
        ),

        // Pinned & Playlists horizontal shelf
        if (_query.trim().isEmpty) ...[
          const SonaraSectionHeader(
            title: 'Disematkan & Playlist',
            caption: 'Koleksi cepat untuk sesi harianmu',
          ),
          SizedBox(
            height: 176,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: [
                // Favorites Hero Tile
                _PlaylistSquareCard(
                  title: 'Favorit kamu',
                  subtitle: '${audio.favoriteIds.length} lagu',
                  color: const Color(0xFFE11D48),
                  icon: Icons.favorite_rounded,
                  onTap: () {
                    final favs = audio.library
                        .where((t) => audio.favoriteIds.contains(t.id))
                        .toList();
                    if (favs.isNotEmpty) {
                      notifier.playTrack(favs.first);
                      showNowPlayingSheet(context);
                    } else {
                      setState(() => _filter = 'favorit');
                    }
                  },
                ),
                const SizedBox(width: 14),
                for (final pl in audio.playlists) ...[
                  _PlaylistSquareCard(
                    title: pl.name,
                    subtitle: '${pl.trackIds.length} lagu',
                    color: Color(pl.accentHex),
                    icon: Icons.queue_music_rounded,
                    onTap: () {
                      final match = audio.library
                          .where((t) => pl.trackIds.contains(t.id))
                          .toList();
                      if (match.isNotEmpty) {
                        notifier.playTrack(match.first);
                        showNowPlayingSheet(context);
                      }
                    },
                  ),
                  const SizedBox(width: 14),
                ],
                _PlaylistSquareCard(
                  title: 'Playlist baru',
                  subtitle: 'Buat koleksi',
                  color: c.isDark
                      ? const Color(0xFF272A36)
                      : const Color(0xFFD1D5DB),
                  icon: Icons.add_rounded,
                  onTap: _createPlaylistDialog,
                ),
              ],
            ),
          ),
        ],

        // Filter & Saved Songs List
        SonaraSectionHeader(
          title: _filter == 'lokal'
              ? 'File Lokal'
              : (_filter == 'favorit' ? 'Lagu Disukai' : 'Semua Lagu'),
          trailing: SizedBox(
            width: 196,
            child: SonaraSegmented<String>(
              height: 32,
              segments: const [
                ('semua', 'Semua'),
                ('favorit', 'Suka'),
                ('lokal', 'Lokal'),
              ],
              value: _filter,
              onChanged: (v) => setState(() => _filter = v),
            ),
          ),
        ),

        SonaraGroup(
          children: filtered.isEmpty
              ? [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _filter == 'lokal'
                              ? Icons.audio_file_outlined
                              : Icons.library_music_outlined,
                          size: 34,
                          color: c.sub,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _filter == 'lokal'
                              ? 'Belum ada file audio lokal'
                              : (_filter == 'favorit'
                                  ? 'Belum ada lagu yang disukai'
                                  : 'Tidak ada lagu yang cocok'),
                          style: SonaraType.rowTitle(c.ink),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _filter == 'lokal'
                              ? 'Impor MP3 atau FLAC dari penyimpanan perangkatmu.'
                              : (_filter == 'favorit'
                                  ? 'Ketuk ikon hati di pemutar untuk menyimpan lagu favorit.'
                                  : 'Coba kata kunci lain atau hapus filter pencarian.'),
                          textAlign: TextAlign.center,
                          style: SonaraType.rowSub(c.sub),
                        ),
                        if (_filter == 'lokal') ...[
                          const SizedBox(height: 14),
                          FilledButton.tonalIcon(
                            onPressed: _importLocalAudio,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Impor File Audio'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ]
              : List.generate(filtered.length, (i) {
                  final track = filtered[i];
                  return _SonaraTrackRow(
                    track: track,
                    isActive: audio.currentTrack?.id == track.id,
                    isPlaying: audio.isPlaying,
                    swipeEnabled: settings.swipeSongInList,
                    showDivider: i < filtered.length - 1,
                    onTap: () {
                      notifier.playTrack(track);
                      showNowPlayingSheet(context);
                    },
                    onMore: () => showSoundShapeModal(context),
                  );
                }),
        ),
      ],
    );
  }
}

class _PlaylistSquareCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _PlaylistSquareCard({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);
    return SizedBox(
      width: 128,
      child: SonaraPressable(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 128,
              height: 128,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    color,
                    Color.alphaBlend(
                      alphaColor(Colors.black, 0.28),
                      color,
                    ),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: alphaColor(Colors.black, c.isDark ? 0.26 : 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Center(
                child: Icon(icon, color: Colors.white, size: 38),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: c.ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: c.sub,
                fontSize: 12,
                fontFeatures: SonaraType.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
