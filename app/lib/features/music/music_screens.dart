import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../desktop/desktop_experience.dart' show SonaraArtworkBox, kSonaraSmoothOut;

class BerandaScreen extends ConsumerStatefulWidget {
  const BerandaScreen({super.key});

  @override
  ConsumerState<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends ConsumerState<BerandaScreen> {
  String _tasteMode = 'Campur'; // 'Akrab' | 'Campur' | 'Baru'

  String _timeGreeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Pagi ini';
    if (h < 15) return 'Siang ini';
    if (h < 19) return 'Sore ini';
    return 'Malam ini';
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 115),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_timeGreeting()}, siap fokus?',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        'Rangkaian dengar 7 hari beruntun • Audio DSP aktif',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: alphaColor(scheme.primary, 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_fire_department_rounded,
                          size: 16, color: scheme.primary),
                      const SizedBox(width: 4),
                      Text(
                        '7 hari',
                        style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text('Selera kamu', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Akrab', label: Text('Akrab')),
                ButtonSegment(value: 'Campur', label: Text('Campur')),
                ButtonSegment(value: 'Baru', label: Text('Baru')),
              ],
              selected: {_tasteMode},
              onSelectionChanged: (v) => setState(() => _tasteMode = v.first),
            ),
            const SizedBox(height: 18),
            Text(
              'Lagu jam segini ($_tasteMode)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: kSonaraSmoothOut,
              child: Column(
                key: ValueKey('mob_taste_$_tasteMode'),
                children: (_tasteMode == 'Akrab'
                        ? ([...audio.library]
                          ..sort((a, b) => b.playCount.compareTo(a.playCount)))
                        : _tasteMode == 'Baru'
                            ? ([...audio.library]..sort(
                                (a, b) => a.playCount.compareTo(b.playCount)))
                            : audio.library)
                    .map((track) {
                  final active = audio.currentTrack?.id == track.id;
                  return SonaraPressable(
                    hoverScale: 1.01,
                    pressScale: 0.98,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: active
                            ? alphaColor(scheme.primary, 0.12)
                            : scheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active
                              ? scheme.primary
                              : Theme.of(context).dividerColor,
                        ),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          onTap: () {
                            ref
                                .read(audioEngineProvider.notifier)
                                .playTrack(track);
                            showNowPlayingSheet(context);
                          },
                          leading: SizedBox(
                            width: 46,
                            height: 46,
                            child: SonaraArtworkBox(
                              artworkUrl: track.artworkUrl,
                              accentHex: track.accentHex,
                              borderRadius: 10,
                            ),
                          ),
                          title: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${track.artist} · ${trackSourceLabel(track.source)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: active
                              ? SonaraMiniEqBars(
                                  isPlaying: audio.isPlaying,
                                  color: scheme.primary,
                                  size: 18,
                                )
                              : Icon(
                                  Icons.play_arrow_rounded,
                                  color: scheme.primary,
                                ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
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

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final scheme = Theme.of(context).colorScheme;
    final filtered = audio.library.where((t) {
      if (_onlyOffline && !t.isLocalFile) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return t.title.toLowerCase().contains(q) ||
          t.artist.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 115),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pustaka',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _importLocalAudio,
                  icon: const Icon(Icons.audio_file_rounded, size: 18),
                  label: const Text('Impor MP3/FLAC'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Cari lagu, artis, atau file tanpa internet...',
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  avatar: const Icon(Icons.library_music_rounded, size: 16),
                  label: Text('Semua (${audio.library.length})'),
                  selected: !_onlyOffline,
                  onSelected: (_) => setState(() => _onlyOffline = false),
                ),
                FilterChip(
                  avatar: const Icon(Icons.offline_pin_rounded, size: 16),
                  label: Text(
                    'Tanpa internet (${audio.library.where((e) => e.isLocalFile).length})',
                  ),
                  selected: _onlyOffline,
                  onSelected: (_) => setState(() => _onlyOffline = true),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...filtered.map(
              (track) => SonaraPressable(
                hoverScale: 1.01,
                pressScale: 0.98,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      onTap: () {
                        ref.read(audioEngineProvider.notifier).playTrack(track);
                        showNowPlayingSheet(context);
                      },
                      leading: SizedBox(
                        width: 44,
                        height: 44,
                        child: SonaraArtworkBox(
                          artworkUrl: track.artworkUrl,
                          accentHex: track.accentHex,
                          borderRadius: 10,
                          fallbackIcon: track.isLocalFile
                              ? Icons.offline_bolt_rounded
                              : Icons.album_rounded,
                        ),
                      ),
                      title: Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${track.artist} · ${trackSourceLabel(track.source)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.tune_rounded),
                        onPressed: () => showSoundShapeModal(context),
                      ),
                    ),
                  ),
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
                switchInCurve: kSonaraSmoothOut,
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
        curve: kSonaraSmoothOut,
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
