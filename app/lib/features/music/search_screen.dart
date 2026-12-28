import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/audio_engine_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../../core/theme/sonara_ui.dart';
import '../desktop/desktop_experience.dart';
import 'music_screens.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOpenDesktopPlayer;

  const SearchScreen({super.key, this.onOpenDesktopPlayer});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _ctrl = TextEditingController();
  String _query = '';
  String _sourceFilter = 'Semua'; // 'Semua' | 'YouTube' | 'Audius'

  static const _moods = [
    (label: 'Fokus Belajar', query: 'lofi study focus', color: 0xFFD97706),
    (label: 'Perjalanan', query: 'acoustic road trip', color: 0xFF0F766E),
    (label: 'Sore Santai', query: 'chill indie', color: 0xFF2563EB),
    (label: 'Malam Tenang', query: 'ambient night piano', color: 0xFF4338CA),
    (label: 'Hujan & Kopi', query: 'rainy jazz acoustic', color: 0xFF475569),
    (label: 'Energi Pagi', query: 'upbeat indie pop', color: 0xFFE11D48),
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String text, {String? source}) async {
    final activeSource = source ?? _sourceFilter;
    setState(() {
      _query = text;
      _sourceFilter = activeSource;
    });
    final clean = text.trim();
    if (clean.isEmpty) return;
    final api = ref.read(sonaraSettingsProvider).apiBaseUrl;
    if (clean.contains('open.spotify.com/')) {
      final res = await ref
          .read(audioEngineProvider.notifier)
          .importSpotifyCollection(clean, apiBaseUrl: api);
      if (mounted && res != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Berhasil memuat ${res.tracks.length} lagu dari "${res.collectionTitle}"',
            ),
          ),
        );
      }
      return;
    }
    await ref.read(audioEngineProvider.notifier).searchOnlineCatalog(
          clean,
          apiBaseUrl: api,
          sourceFilter: activeSource,
        );
  }

  void _openPlayer() {
    if (widget.onOpenDesktopPlayer != null) {
      widget.onOpenDesktopPlayer!();
    } else {
      showNowPlayingSheet(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final c = SonaraColors.of(context);
    final isDesktop = MediaQuery.of(context).size.width >= 1024;
    final canPop = !isDesktop && Navigator.of(context).canPop();
    final q = _query.trim().toLowerCase();

    final localMatches = q.isEmpty
        ? const <SonaraTrack>[]
        : audio.library
            .where((t) =>
                t.title.toLowerCase().contains(q) ||
                t.artist.toLowerCase().contains(q) ||
                t.album.toLowerCase().contains(q))
            .toList();

    final body = ListView(
      physics: const BouncingScrollPhysics(),
      padding: isDesktop
          ? const EdgeInsets.fromLTRB(92, 76, 28, 120)
          : const EdgeInsets.fromLTRB(18, 12, 18, 140),
      children: [
        Row(
          children: [
            if (canPop) ...[
              SonaraCircleButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Kembali',
                size: 38,
                onTap: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                'Cari',
                style: SonaraType.largeTitle(c.ink).copyWith(
                  fontSize: isDesktop ? 34 : 30,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Search input capsule
        TextField(
          controller: _ctrl,
          autofocus: canPop,
          onSubmitted: _runSearch,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'Lagu, artis, album, atau tempel tautan',
            hintStyle: TextStyle(color: c.sub, fontSize: 14),
            prefixIcon: Icon(Icons.search_rounded, color: c.sub),
            filled: true,
            fillColor: c.fill,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(color: c.hairline, width: 0.8),
            ),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    tooltip: 'Bersihkan',
                    icon: Icon(Icons.cancel_rounded, color: c.sub, size: 19),
                    onPressed: () {
                      _ctrl.clear();
                      setState(() => _query = '');
                    },
                  )
                : IconButton(
                    tooltip: 'Jalankan pencarian',
                    icon: Icon(Icons.arrow_forward_rounded, color: c.ink),
                    onPressed: () => _runSearch(_ctrl.text),
                  ),
          ),
        ),
        const SizedBox(height: 12),

        // Catalog Source Segmented Filter
        SonaraSegmented<String>(
          height: 34,
          segments: const [
            ('Semua', 'Spotify & HD'),
            ('YouTube', 'YT Music'),
            ('Audius', 'Audius'),
          ],
          value: _sourceFilter,
          onChanged: (src) {
            if (_ctrl.text.trim().isNotEmpty) {
              _runSearch(_ctrl.text, source: src);
            } else {
              setState(() => _sourceFilter = src);
            }
          },
        ),
        const SizedBox(height: 18),

        if (q.isEmpty) ...[
          if (audio.recentSearches.isNotEmpty) ...[
            SonaraSectionHeader(
              title: 'Terakhir Dicari',
              padding: const EdgeInsets.only(bottom: 10),
              trailing: TextButton(
                onPressed: notifier.clearRecentSearches,
                child: const Text('Bersihkan'),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: audio.recentSearches
                  .map(
                    (s) => ActionChip(
                      avatar: Icon(Icons.history_rounded, size: 15, color: c.sub),
                      label: Text(s),
                      backgroundColor: c.surface,
                      side: BorderSide(color: c.hairline),
                      onPressed: () {
                        _ctrl.text = s;
                        _runSearch(s);
                      },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 22),
          ],
          const SonaraSectionHeader(
            title: 'Suasana & Momen',
            caption: 'Pilih nuansa musik untuk aktivitasmu',
            padding: EdgeInsets.only(bottom: 12),
          ),
          LayoutBuilder(
            builder: (context, box) {
              final cols = isDesktop ? 3 : (box.maxWidth >= 520 ? 3 : 2);
              const gap = 12.0;
              final tileW = (box.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: List.generate(_moods.length, (i) {
                  final m = _moods[i];
                  final sample = audio.library.isNotEmpty
                      ? audio.library[i % audio.library.length]
                      : null;
                  return SizedBox(
                    width: tileW,
                    height: 98,
                    child: SonaraPressable(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _ctrl.text = m.query;
                        _runSearch(m.query);
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(m.color),
                                Color.alphaBlend(
                                  alphaColor(Colors.black, 0.34),
                                  Color(m.color),
                                ),
                              ],
                            ),
                          ),
                          child: Stack(
                            children: [
                              if (sample != null)
                                Positioned(
                                  right: -10,
                                  bottom: -10,
                                  child: Transform.rotate(
                                    angle: 0.22,
                                    child: Container(
                                      width: 72,
                                      height: 72,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: [
                                          BoxShadow(
                                            color: alphaColor(Colors.black, 0.28),
                                            blurRadius: 10,
                                          ),
                                        ],
                                      ),
                                      child: SonaraArtworkBox(
                                        artworkUrl: sample.artworkUrl,
                                        accentHex: sample.accentHex,
                                        borderRadius: 12,
                                        iconSize: 22,
                                      ),
                                    ),
                                  ),
                                ),
                              Positioned(
                                left: 14,
                                bottom: 12,
                                right: 56,
                                child: Text(
                                  m.label,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    height: 1.15,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ] else ...[
          if (localMatches.isNotEmpty) ...[
            const SonaraSectionHeader(
              title: 'Di Pustaka Kamu',
              padding: EdgeInsets.only(bottom: 10),
            ),
            SonaraGroup(
              children: List.generate(localMatches.length, (i) {
                return _resultRow(
                  context,
                  c,
                  localMatches[i],
                  notifier,
                  showDivider: i < localMatches.length - 1,
                );
              }),
            ),
            const SizedBox(height: 18),
          ],
          SonaraSectionHeader(
            title: 'Katalog $_sourceFilter',
            padding: const EdgeInsets.only(bottom: 10),
            trailing: audio.searchingOnline
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
          ),
          if (!audio.searchingOnline && audio.onlineResults.isEmpty)
            SonaraGroup(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
              children: [
                Icon(Icons.travel_explore_rounded, color: c.sub, size: 30),
                const SizedBox(height: 8),
                Text(
                  'Cari "$_query" di katalog online',
                  textAlign: TextAlign.center,
                  style: SonaraType.rowTitle(c.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tekan tombol panah atau Enter di keyboard untuk mengambil lagu dari $_sourceFilter.',
                  textAlign: TextAlign.center,
                  style: SonaraType.rowSub(c.sub),
                ),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: () => _runSearch(_ctrl.text),
                  child: const Text('Cari Sekarang'),
                ),
              ],
            )
          else if (audio.onlineResults.isNotEmpty)
            SonaraGroup(
              children: List.generate(audio.onlineResults.length, (i) {
                return _resultRow(
                  context,
                  c,
                  audio.onlineResults[i],
                  notifier,
                  showDivider: i < audio.onlineResults.length - 1,
                );
              }),
            ),
        ],
      ],
    );

    if (isDesktop) return body;
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(child: body),
    );
  }

  Widget _resultRow(
    BuildContext context,
    SonaraColors c,
    SonaraTrack t,
    AudioEngineNotifier notifier, {
    required bool showDivider,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        notifier.playTrack(t);
        _openPlayer();
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 14),
        child: Row(
          children: [
            SizedBox(
              width: 46,
              height: 46,
              child: SonaraArtworkBox(
                artworkUrl: t.artworkUrl,
                accentHex: t.accentHex,
                borderRadius: 10,
                iconSize: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(0, 11, 10, 11),
                decoration: BoxDecoration(
                  border: showDivider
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
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SonaraType.rowTitle(c.ink),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${t.artist} · ${trackSourceLabel(t.source)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SonaraType.rowSub(c.sub),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.play_circle_outline_rounded,
                      color: c.accent,
                      size: 24,
                    ),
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
