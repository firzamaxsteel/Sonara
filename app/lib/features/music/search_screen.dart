import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_tokens.dart';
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
  String _sourceFilter = 'Semua';

  static const _sourceFilters = [
    'Semua',
    'YouTube',
    'Audius',
    'R2',
    'Video',
  ];

  static const _moods = [
    (label: 'Fokus', query: 'lofi study focus', color: 0xFFFF7A1A),
    (label: 'Bepergian', query: 'acoustic road trip', color: 0xFF169E74),
    (label: 'Santai', query: 'chill indie', color: 0xFF2563EB),
    (label: 'Gaming', query: 'electronic synthwave', color: 0xFF7C3AED),
    (label: 'Sedih', query: 'sad piano acoustic', color: 0xFF475569),
    (label: 'Semangat', query: 'upbeat workout', color: 0xFFDC2626),
    (label: 'Tidur', query: 'ambient sleep calm', color: 0xFF0F766E),
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _runSearch(String text) {
    setState(() => _query = text);
    final api = ref.read(sonaraSettingsProvider).apiBaseUrl;
    ref.read(audioEngineProvider.notifier).searchOnlineCatalog(
          text,
          apiBaseUrl: api,
          sourceFilter: _sourceFilter,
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
    final scheme = Theme.of(context).colorScheme;
    final isDesktop = MediaQuery.of(context).size.width >= 1024;
    final q = _query.trim().toLowerCase();

    final localMatches = q.isEmpty
        ? const <SonaraTrack>[]
        : audio.library
            .where((t) =>
                t.title.toLowerCase().contains(q) ||
                t.artist.toLowerCase().contains(q) ||
                t.album.toLowerCase().contains(q))
            .toList();

    return SafeArea(
      child: ListView(
        padding: isDesktop
            ? const EdgeInsets.fromLTRB(92, 74, 28, 110)
            : const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          Text(
            'Cari lagu, artis, atau lirik',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: isDesktop ? 32 : 24,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            onSubmitted: _runSearch,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Cari di Audius, YouTube, Cloud R2, atau pustaka...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _ctrl.clear();
                        _runSearch('');
                      },
                    )
                  : IconButton(
                      icon: const Icon(Icons.arrow_forward_rounded),
                      onPressed: () => _runSearch(_ctrl.text),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _sourceFilters.map((f) {
                final active = _sourceFilter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: active,
                    onSelected: (_) {
                      setState(() => _sourceFilter = f);
                      if (_query.trim().isNotEmpty) {
                        _runSearch(_query);
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          if (q.isEmpty) ...[
            if (audio.recentSearches.isNotEmpty) ...[
              Row(
                children: [
                  Text(
                    'Pencarian terakhir',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: notifier.clearRecentSearches,
                    child: const Text('Hapus'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: audio.recentSearches
                    .map(
                      (s) => ActionChip(
                        avatar: const Icon(Icons.history_rounded, size: 15),
                        label: Text(s),
                        onPressed: () {
                          _ctrl.text = s;
                          _runSearch(s);
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),
            ],
            Text(
              'Suasana dan momen',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: List.generate(_moods.length, (i) {
                final m = _moods[i];
                final sample = audio.library.isNotEmpty
                    ? audio.library[i % audio.library.length]
                    : null;
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    _ctrl.text = m.query;
                    _runSearch(m.query);
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: isDesktop ? 184 : 158,
                      height: 88,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(m.color),
                            alphaColor(Color(m.color), 0.58),
                          ],
                        ),
                      ),
                      child: Stack(
                        children: [
                          if (sample != null)
                            Positioned(
                              right: -10,
                              bottom: -8,
                              child: Transform.rotate(
                                angle: -0.18,
                                child: SizedBox(
                                  width: 68,
                                  height: 68,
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
                            right: 60,
                            child: Text(
                              m.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ] else ...[
            if (localMatches.isNotEmpty) ...[
              Text(
                'Di Pustaka Lokal',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              ...localMatches.map((t) => _trackTile(context, t, notifier)),
              const SizedBox(height: 16),
            ],
            Row(
              children: [
                Text(
                  'Katalog Multi-Sumber ($_sourceFilter)',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                if (audio.searchingOnline)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (!audio.searchingOnline && audio.onlineResults.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Text(
                  'Tekan Enter untuk mencari "$q" di Audius (full-length), YouTube Official (via Worker), dan Cloud R2.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ...audio.onlineResults.map((t) => _trackTile(context, t, notifier)),
          ],
        ],
      ),
    );
  }

  Widget _trackTile(
    BuildContext context,
    SonaraTrack t,
    AudioEngineNotifier notifier,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Color(t.accentHex),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              t.source == TrackSource.youtube
                  ? Icons.smart_display_rounded
                  : Icons.music_note_rounded,
              color: Colors.white,
            ),
          ),
          title: Text(
            t.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${t.artist} · ${trackSourceLabel(t.source)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: IconButton(
            icon: const Icon(Icons.play_arrow_rounded),
            onPressed: () {
              notifier.playTrack(t);
              _openPlayer();
            },
          ),
          onTap: () {
            notifier.playTrack(t);
            _openPlayer();
          },
        ),
      ),
    );
  }
}
