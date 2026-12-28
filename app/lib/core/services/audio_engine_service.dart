import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:convert';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' as yte;

enum TrackSource { local, r2, audius, youtube, spotify }

String trackSourceLabel(TrackSource source) {
  switch (source) {
    case TrackSource.local:
      return 'Lokal';
    case TrackSource.r2:
      return 'Cloud R2';
    case TrackSource.audius:
      return 'Audius';
    case TrackSource.youtube:
      return 'YouTube';
    case TrackSource.spotify:
      return 'Spotify';
  }
}

class SonaraTrack {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String sourcePathOrUrl;
  final Duration duration;
  final Duration reffStart;
  final int accentHex;
  final bool isLocalFile;
  final TrackSource source;
  final String? videoId;
  final String? artworkUrl;
  final int playCount;

  const SonaraTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.sourcePathOrUrl,
    required this.duration,
    required this.reffStart,
    required this.accentHex,
    this.isLocalFile = false,
    this.source = TrackSource.audius,
    this.videoId,
    this.artworkUrl,
    this.playCount = 0,
  });

  SonaraTrack copyWith({
    int? playCount,
    TrackSource? source,
    String? videoId,
    String? artworkUrl,
  }) {
    return SonaraTrack(
      id: id,
      title: title,
      artist: artist,
      album: album,
      sourcePathOrUrl: sourcePathOrUrl,
      duration: duration,
      reffStart: reffStart,
      accentHex: accentHex,
      isLocalFile: isLocalFile,
      source: source ?? this.source,
      videoId: videoId ?? this.videoId,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      playCount: playCount ?? this.playCount,
    );
  }
}

class SonaraPlaylist {
  final String id;
  final String name;
  final int accentHex;
  final List<String> trackIds;

  const SonaraPlaylist({
    required this.id,
    required this.name,
    required this.accentHex,
    required this.trackIds,
  });

  SonaraPlaylist copyWith({
    String? name,
    int? accentHex,
    List<String>? trackIds,
  }) {
    return SonaraPlaylist(
      id: id,
      name: name ?? this.name,
      accentHex: accentHex ?? this.accentHex,
      trackIds: trackIds ?? this.trackIds,
    );
  }
}

class LyricLine {
  final Duration timestamp;
  final String text;
  final bool isSecondSinger;

  const LyricLine({
    required this.timestamp,
    required this.text,
    this.isSecondSinger = false,
  });
}

class AudioState {
  final List<SonaraTrack> library;
  final List<SonaraTrack> queue;
  final List<SonaraPlaylist> playlists;
  final Set<String> favoriteIds;
  final List<String> recentSearches;
  final SonaraTrack? currentTrack;
  final bool isPlaying;
  final bool shuffleEnabled;
  final bool repeatOne;
  final bool autoContinue;
  final int sleepTimerMinutes;
  final bool videoMode;
  final double volume;
  final Duration position;
  final Duration duration;
  final String soundPreset;
  final double padWarmBright; // -1.0 (Hangat) .. 1.0 (Terang)
  final double padNearWide; // -1.0 (Dekat) .. 1.0 (Lapang)
  final double bassDb;
  final double roomReverb;
  final double speedRate;
  final int octaveShift; // -1, 0, +1
  final bool bypassOriginal;
  final List<double> eqBands; // 10-band EQ (-6 .. +6 dB)
  final double preampDb;
  final String autoEqProfile;
  final double vocalLevel;
  final List<SonaraTrack> onlineResults;
  final bool searchingOnline;
  final String activeSearchSource; // 'Semua' | 'YouTube' | 'Audius' | 'R2'
  final List<LyricLine> lyrics;
  final bool loadingLyrics;
  final int lyricsOffsetMs;
  final int lyricsSizeIndex; // 0: Kecil, 1: Sedang, 2: Besar
  final List<int> weeklyMinutes; // 7 hari (Sen..Min)

  const AudioState({
    required this.library,
    this.queue = const [],
    this.playlists = const [],
    this.favoriteIds = const {},
    this.recentSearches = const [],
    this.currentTrack,
    this.isPlaying = false,
    this.shuffleEnabled = false,
    this.repeatOne = false,
    this.autoContinue = true,
    this.sleepTimerMinutes = 0,
    this.videoMode = false,
    this.volume = 0.85,
    this.position = Duration.zero,
    this.duration = const Duration(minutes: 3, seconds: 20),
    this.soundPreset = 'Jernih',
    this.padWarmBright = 0.2,
    this.padNearWide = 0.0,
    this.bassDb = 1.0,
    this.roomReverb = 0.0,
    this.speedRate = 1.0,
    this.octaveShift = 0,
    this.bypassOriginal = false,
    this.eqBands = const [1, 1, 0, 0, 1, 2, 2, 1, 1, 0],
    this.preampDb = 0.0,
    this.autoEqProfile = 'Datar',
    this.vocalLevel = 1.0,
    this.onlineResults = const [],
    this.searchingOnline = false,
    this.activeSearchSource = 'Semua',
    this.lyrics = const [],
    this.loadingLyrics = false,
    this.lyricsOffsetMs = 0,
    this.lyricsSizeIndex = 1,
    this.weeklyMinutes = const [0, 0, 0, 0, 0, 0, 0],
  });

  int get totalWeeklyMinutes =>
      weeklyMinutes.fold<int>(0, (sum, m) => sum + m);

  bool isFavorite(String id) => favoriteIds.contains(id);

  AudioState copyWith({
    List<SonaraTrack>? library,
    List<SonaraTrack>? queue,
    List<SonaraPlaylist>? playlists,
    Set<String>? favoriteIds,
    List<String>? recentSearches,
    SonaraTrack? currentTrack,
    bool? isPlaying,
    bool? shuffleEnabled,
    bool? repeatOne,
    bool? autoContinue,
    int? sleepTimerMinutes,
    bool? videoMode,
    double? volume,
    Duration? position,
    Duration? duration,
    String? soundPreset,
    double? padWarmBright,
    double? padNearWide,
    double? bassDb,
    double? roomReverb,
    double? speedRate,
    int? octaveShift,
    bool? bypassOriginal,
    List<double>? eqBands,
    double? preampDb,
    String? autoEqProfile,
    double? vocalLevel,
    List<SonaraTrack>? onlineResults,
    bool? searchingOnline,
    String? activeSearchSource,
    List<LyricLine>? lyrics,
    bool? loadingLyrics,
    int? lyricsOffsetMs,
    int? lyricsSizeIndex,
    List<int>? weeklyMinutes,
  }) {
    return AudioState(
      library: library ?? this.library,
      queue: queue ?? this.queue,
      playlists: playlists ?? this.playlists,
      favoriteIds: favoriteIds ?? this.favoriteIds,
      recentSearches: recentSearches ?? this.recentSearches,
      currentTrack: currentTrack ?? this.currentTrack,
      isPlaying: isPlaying ?? this.isPlaying,
      shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
      repeatOne: repeatOne ?? this.repeatOne,
      autoContinue: autoContinue ?? this.autoContinue,
      sleepTimerMinutes: sleepTimerMinutes ?? this.sleepTimerMinutes,
      videoMode: videoMode ?? this.videoMode,
      volume: volume ?? this.volume,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      soundPreset: soundPreset ?? this.soundPreset,
      padWarmBright: padWarmBright ?? this.padWarmBright,
      padNearWide: padNearWide ?? this.padNearWide,
      bassDb: bassDb ?? this.bassDb,
      roomReverb: roomReverb ?? this.roomReverb,
      speedRate: speedRate ?? this.speedRate,
      octaveShift: octaveShift ?? this.octaveShift,
      bypassOriginal: bypassOriginal ?? this.bypassOriginal,
      eqBands: eqBands ?? this.eqBands,
      preampDb: preampDb ?? this.preampDb,
      autoEqProfile: autoEqProfile ?? this.autoEqProfile,
      vocalLevel: vocalLevel ?? this.vocalLevel,
      onlineResults: onlineResults ?? this.onlineResults,
      searchingOnline: searchingOnline ?? this.searchingOnline,
      activeSearchSource: activeSearchSource ?? this.activeSearchSource,
      lyrics: lyrics ?? this.lyrics,
      loadingLyrics: loadingLyrics ?? this.loadingLyrics,
      lyricsOffsetMs: lyricsOffsetMs ?? this.lyricsOffsetMs,
      lyricsSizeIndex: lyricsSizeIndex ?? this.lyricsSizeIndex,
      weeklyMinutes: weeklyMinutes ?? this.weeklyMinutes,
    );
  }
}

const List<String> soundPresets = [
  'Asli',
  'Bass tebal',
  'Jernih',
  'Lirih',
  'Konser',
  'Keliling',
  'Lo-fi',
  'Pelan + gema',
  'Cepat',
  'Melesat',
];

const List<LyricLine> _sampleLyrics = [
  LyricLine(
    timestamp: Duration(seconds: 0),
    text: 'Lirik belum tersedia untuk lagu ini.',
  ),
];

const List<SonaraTrack> _defaultTracks = [
  SonaraTrack(
    id: 'yt_init_1',
    title: 'Celengan Rindu',
    artist: 'Fiersa Besari',
    album: 'Tempat Aku Pulang',
    sourcePathOrUrl: '',
    duration: Duration(minutes: 3, seconds: 42),
    reffStart: Duration(seconds: 58),
    accentHex: 0xFFFF7A1A,
    source: TrackSource.youtube,
    playCount: 12,
  ),
  SonaraTrack(
    id: 'yt_init_2',
    title: 'Hati-Hati di Jalan',
    artist: 'Tulus',
    album: 'Manusia',
    sourcePathOrUrl: '',
    duration: Duration(minutes: 4, seconds: 2),
    reffStart: Duration(seconds: 62),
    accentHex: 0xFF169E74,
    source: TrackSource.youtube,
    playCount: 10,
  ),
  SonaraTrack(
    id: 'yt_init_3',
    title: 'Satu Bulan',
    artist: 'Bernadya',
    album: 'Sialnya, Hidup Harus Tetap Berjalan',
    sourcePathOrUrl: '',
    duration: Duration(minutes: 3, seconds: 20),
    reffStart: Duration(seconds: 50),
    accentHex: 0xFF4B2A8C,
    source: TrackSource.youtube,
    playCount: 8,
  ),
];

const List<SonaraPlaylist> _defaultPlaylists = [
  SonaraPlaylist(
    id: 'pl_fokus',
    name: 'Fokus Belajar',
    accentHex: 0xFFFF7A1A,
    trackIds: ['yt_init_1', 'yt_init_2'],
  ),
  SonaraPlaylist(
    id: 'pl_sore',
    name: 'Perjalanan Sore',
    accentHex: 0xFF169E74,
    trackIds: ['yt_init_2', 'yt_init_3'],
  ),
  SonaraPlaylist(
    id: 'pl_malam',
    name: 'Teman Lembur',
    accentHex: 0xFF4B2A8C,
    trackIds: ['yt_init_1', 'yt_init_3'],
  ),
];

class AudioEngineNotifier extends StateNotifier<AudioState> {
  Player? _player;
  Timer? _simTimer;
  Timer? _sleepTimer;
  bool _hasLoadedMedia = false;
  final Dio _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8)));
  final yte.YoutubeExplode _yt = yte.YoutubeExplode();
  final Map<String, String> _ytStreamCache = {};

  AudioEngineNotifier()
      : super(AudioState(
          library: _defaultTracks,
          queue: _defaultTracks,
          playlists: _defaultPlaylists,
          favoriteIds: const {},
          currentTrack: _defaultTracks.first,
          lyrics: _sampleLyrics,
        )) {
    _initPlayer();
    unawaited(_loadPopularCatalog());
  }

  String _cleanYtArtist(String author) {
    return author
        .replaceAll(RegExp(r'\s*-\s*Topic$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s*VEVO$', caseSensitive: false), '')
        .trim();
  }

  String _cleanYtTitle(String title) {
    return title
        .replaceAll(
          RegExp(
            r'\s*[\(\[]\s*(official\s*(music\s*)?(video|audio|lyric\s*video|mv)|lyrics?|lirik|hd|4k|audio)\s*[\)\]]',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
  }

  Future<List<SonaraTrack>> _searchYoutubeTracks(
    String query, {
    int limit = 12,
  }) async {
    final out = <SonaraTrack>[];
    final seen = <String>{};
    const palette = [
      0xFFFF7A1A,
      0xFF169E74,
      0xFF4B2A8C,
      0xFFD97706,
      0xFF2563EB,
      0xFFDC2626,
    ];
    try {
      final results = await _yt.search.search(query);
      for (final v in results) {
        if (out.length >= limit) break;
        final vid = v.id.value;
        if (vid.isEmpty || !seen.add(vid)) continue;
        final dur = v.duration ?? const Duration(minutes: 3, seconds: 30);
        // Skip ultra-long mixes (> 15 min) and shorts (< 45 sec)
        if (dur.inSeconds < 45 || dur.inMinutes > 15) continue;
        final cleanTitle = _cleanYtTitle(v.title);
        final cleanArtist = _cleanYtArtist(v.author);
        out.add(SonaraTrack(
          id: 'yt_$vid',
          title: cleanTitle.isNotEmpty ? cleanTitle : v.title,
          artist: cleanArtist.isNotEmpty ? cleanArtist : v.author,
          album: 'YouTube',
          sourcePathOrUrl: 'https://www.youtube.com/watch?v=$vid',
          duration: dur,
          reffStart: Duration(seconds: (dur.inSeconds * 0.28).round()),
          accentHex: palette[out.length % palette.length],
          source: TrackSource.youtube,
          videoId: vid,
          artworkUrl: v.thumbnails.highResUrl,
          playCount: (limit - out.length).clamp(1, limit),
        ));
      }
    } catch (_) {}
    return out;
  }

  Future<String?> _resolveYoutubeAudioUrl(String videoId) async {
    final cached = _ytStreamCache[videoId];
    if (cached != null && cached.isNotEmpty) return cached;
    try {
      final manifest = await _yt.videos.streams.getManifest(
        videoId,
        ytClients: const [
          yte.YoutubeApiClient.androidVr,
          yte.YoutubeApiClient.safari,
        ],
      );
      if (manifest.audioOnly.isNotEmpty) {
        final url = manifest.audioOnly.withHighestBitrate().url.toString();
        _ytStreamCache[videoId] = url;
        return url;
      }
      if (manifest.muxed.isNotEmpty) {
        final url = manifest.muxed.withHighestBitrate().url.toString();
        _ytStreamCache[videoId] = url;
        return url;
      }
    } catch (_) {
      try {
        final manifest = await _yt.videos.streams.getManifest(videoId);
        if (manifest.audioOnly.isNotEmpty) {
          final url = manifest.audioOnly.withHighestBitrate().url.toString();
          _ytStreamCache[videoId] = url;
          return url;
        }
      } catch (_) {}
    }
    return null;
  }

  Future<void> _loadPopularCatalog() async {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) return;
    final indo = await _searchYoutubeTracks(
      'lagu pop indonesia hits terbaru official audio',
      limit: 8,
    );
    final global = await _searchYoutubeTracks(
      'top pop hits music official audio',
      limit: 6,
    );
    final seen = <String>{};
    final loaded = <SonaraTrack>[];
    for (final t in [...indo, ...global]) {
      if (seen.add(t.id)) loaded.add(t);
    }

    if (loaded.isNotEmpty && mounted) {
      final updatedPlaylists = [
        SonaraPlaylist(
          id: 'pl_fokus',
          name: 'Pop Indonesia',
          accentHex: 0xFFFF7A1A,
          trackIds: indo.map((t) => t.id).toList(),
        ),
        SonaraPlaylist(
          id: 'pl_sore',
          name: 'Hits Global',
          accentHex: 0xFF169E74,
          trackIds: global.map((t) => t.id).toList(),
        ),
        SonaraPlaylist(
          id: 'pl_malam',
          name: 'Putar Ulang',
          accentHex: 0xFF4B2A8C,
          trackIds: loaded.take(6).map((t) => t.id).toList(),
        ),
      ];
      state = state.copyWith(
        library: loaded,
        queue: loaded,
        playlists: updatedPlaylists,
        currentTrack: state.isPlaying ? state.currentTrack : loaded.first,
      );
      if (!state.isPlaying) {
        unawaited(fetchLrclibLyrics(loaded.first.title, loaded.first.artist));
      }
    }
  }

  void _initPlayer() {
    try {
      _player = Player();
      _player!.stream.playing.listen((playing) {
        if (mounted) state = state.copyWith(isPlaying: playing);
      });
      _player!.stream.position.listen((pos) {
        if (mounted) state = state.copyWith(position: pos);
      });
      _player!.stream.duration.listen((dur) {
        if (mounted && dur > Duration.zero) {
          state = state.copyWith(duration: dur);
        }
      });
    } catch (_) {
      _player = null;
    }
  }

  Future<void> addLocalTrack(String path, String fileName) async {
    final cleanTitle = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');
    final track = SonaraTrack(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      title: cleanTitle,
      artist: 'File Lokal',
      album: 'Tanpa Internet',
      sourcePathOrUrl: path,
      duration: const Duration(minutes: 3, seconds: 30),
      reffStart: const Duration(seconds: 50),
      accentHex: 0xFFFF7A1A,
      isLocalFile: true,
      source: TrackSource.local,
    );
    state = state.copyWith(
      library: [track, ...state.library],
      queue: [track, ...state.queue],
    );
    await playTrack(track);
  }

  void createPlaylist(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    const palette = [0xFFFF7A1A, 0xFF169E74, 0xFF4B2A8C, 0xFF2563EB, 0xFFD97706];
    final pl = SonaraPlaylist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: clean,
      accentHex: palette[state.playlists.length % palette.length],
      trackIds: state.currentTrack != null ? [state.currentTrack!.id] : const [],
    );
    state = state.copyWith(playlists: [...state.playlists, pl]);
  }

  void toggleFavorite(String trackId) {
    final next = Set<String>.from(state.favoriteIds);
    if (next.contains(trackId)) {
      next.remove(trackId);
    } else {
      next.add(trackId);
    }
    state = state.copyWith(favoriteIds: next);
  }

  void toggleShuffle() {
    state = state.copyWith(shuffleEnabled: !state.shuffleEnabled);
  }

  void toggleRepeatOne() {
    state = state.copyWith(repeatOne: !state.repeatOne);
  }

  void setAutoContinue(bool value) {
    state = state.copyWith(autoContinue: value);
  }

  void setVideoMode(bool value) {
    state = state.copyWith(videoMode: value);
  }

  void setLyricsOffsetMs(int offsetMs) {
    state = state.copyWith(lyricsOffsetMs: offsetMs.clamp(-5000, 5000));
  }

  void cycleLyricsSize() {
    state = state.copyWith(lyricsSizeIndex: (state.lyricsSizeIndex + 1) % 3);
  }

  void clearQueue() {
    final cur = state.currentTrack;
    state = state.copyWith(queue: cur != null ? [cur] : const []);
  }

  void setSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    state = state.copyWith(sleepTimerMinutes: minutes);
    if (minutes > 0) {
      _sleepTimer = Timer(Duration(minutes: minutes), () {
        if (!mounted) return;
        if (state.isPlaying) {
          togglePlayPause();
        }
        state = state.copyWith(sleepTimerMinutes: 0);
      });
    }
  }

  Future<void> setVolume(double v) async {
    final clamped = v.clamp(0.0, 1.0);
    state = state.copyWith(volume: clamped);
    try {
      await _player?.setVolume(clamped * 100.0);
    } catch (_) {}
  }

  Future<void> playNext() async {
    final list = state.queue.isNotEmpty ? state.queue : state.library;
    if (list.isEmpty) return;
    if (state.shuffleEnabled && list.length > 1) {
      final pick = list[Random().nextInt(list.length)];
      await playTrack(pick);
      return;
    }
    final idx = list.indexWhere((t) => t.id == state.currentTrack?.id);
    final nextIdx = idx < 0 ? 0 : (idx + 1) % list.length;
    await playTrack(list[nextIdx]);
  }

  Future<void> playPrevious() async {
    final list = state.queue.isNotEmpty ? state.queue : state.library;
    if (list.isEmpty) return;
    if (state.position.inSeconds > 4) {
      await seek(Duration.zero);
      return;
    }
    final idx = list.indexWhere((t) => t.id == state.currentTrack?.id);
    final prevIdx = idx <= 0 ? list.length - 1 : idx - 1;
    await playTrack(list[prevIdx]);
  }

  Future<void> playTrack(SonaraTrack track) async {
    _simTimer?.cancel();
    final updatedLib = state.library
        .map((t) => t.id == track.id ? t.copyWith(playCount: t.playCount + 1) : t)
        .toList();
    final inQueue = state.queue.any((t) => t.id == track.id);
    final nextQueue = inQueue ? state.queue : [track, ...state.queue];

    state = state.copyWith(
      library: updatedLib,
      queue: nextQueue,
      currentTrack: track.copyWith(playCount: track.playCount + 1),
      position: Duration.zero,
      duration: track.duration,
      isPlaying: true,
    );

    unawaited(fetchLrclibLyrics(track.title, track.artist));

    if (_player == null) {
      _startSimulatedTicker();
      return;
    }

    String? playableUrl;
    if (track.isLocalFile) {
      playableUrl = track.sourcePathOrUrl;
    } else if (track.source == TrackSource.youtube) {
      String? vid = track.videoId;
      if (vid == null || vid.isEmpty) {
        final matched = await _searchYoutubeTracks(
          '${track.title} ${track.artist} official audio',
          limit: 1,
        );
        if (matched.isNotEmpty) {
          vid = matched.first.videoId;
        }
      }
      if (vid != null && vid.isNotEmpty) {
        playableUrl = await _resolveYoutubeAudioUrl(vid);
      }
    } else if (track.sourcePathOrUrl.isNotEmpty) {
      playableUrl = track.sourcePathOrUrl;
    }

    if (!mounted || state.currentTrack?.id != track.id) return;

    if (playableUrl != null && playableUrl.isNotEmpty) {
      try {
        _hasLoadedMedia = true;
        await _player!.open(Media(playableUrl));
        await _player!.setVolume(state.volume * 100.0);
        await _player!.setRate(state.speedRate);
        await _applyLibmpvFilters();
      } catch (_) {
        _startSimulatedTicker();
      }
    } else {
      _startSimulatedTicker();
    }
  }

  void _startSimulatedTicker() {
    _simTimer?.cancel();
    _simTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !state.isPlaying) return;
      final next = state.position + const Duration(seconds: 1);
      if (next >= state.duration) {
        if (state.repeatOne) {
          state = state.copyWith(position: Duration.zero);
        } else if (state.autoContinue) {
          unawaited(playNext());
        } else {
          state = state.copyWith(isPlaying: false, position: Duration.zero);
        }
      } else {
        state = state.copyWith(position: next);
      }
    });
  }

  Future<void> togglePlayPause() async {
    final track = state.currentTrack;
    if (track == null) return;
    if (_player != null) {
      if (!_hasLoadedMedia) {
        await playTrack(track);
        return;
      }
      await _player!.playOrPause();
    } else {
      final next = !state.isPlaying;
      state = state.copyWith(isPlaying: next);
      if (next) {
        _startSimulatedTicker();
      } else {
        _simTimer?.cancel();
      }
    }
  }

  Future<void> seek(Duration target) async {
    state = state.copyWith(position: target);
    if (_hasLoadedMedia && _player != null) {
      await _player!.seek(target);
    }
  }

  Future<void> jumpToReff() async {
    final reff = state.currentTrack?.reffStart ?? const Duration(seconds: 50);
    await seek(reff);
  }

  Future<void> selectPreset(String preset) async {
    double bass = 0;
    double room = 0;
    double speed = 1.0;
    double wb = 0.0;
    double nw = 0.0;
    switch (preset) {
      case 'Bass tebal':
        bass = 5.0;
        wb = -0.6;
        break;
      case 'Jernih':
        bass = 1.0;
        wb = 0.4;
        break;
      case 'Lirih':
        bass = -1.5;
        wb = -0.2;
        break;
      case 'Konser':
        room = 0.65;
        nw = 0.7;
        break;
      case 'Keliling':
        room = 0.45;
        nw = 0.9;
        break;
      case 'Lo-fi':
        wb = -0.7;
        speed = 0.92;
        room = 0.3;
        break;
      case 'Pelan + gema':
        speed = 0.85;
        room = 0.75;
        break;
      case 'Cepat':
        speed = 1.15;
        break;
      case 'Melesat':
        speed = 1.25;
        break;
      default:
        break;
    }
    state = state.copyWith(
      soundPreset: preset,
      bassDb: bass,
      roomReverb: room,
      speedRate: speed,
      padWarmBright: wb,
      padNearWide: nw,
      bypassOriginal: preset == 'Asli',
    );
    await _applyLibmpvFilters();
  }

  Future<void> updateSoundControls({
    double? padWarmBright,
    double? padNearWide,
    double? bassDb,
    double? roomReverb,
    double? speedRate,
    int? octaveShift,
    bool? bypassOriginal,
    List<double>? eqBands,
    double? preampDb,
    String? autoEqProfile,
    double? vocalLevel,
  }) async {
    state = state.copyWith(
      padWarmBright: padWarmBright,
      padNearWide: padNearWide,
      bassDb: bassDb,
      roomReverb: roomReverb,
      speedRate: speedRate,
      octaveShift: octaveShift,
      bypassOriginal: bypassOriginal,
      eqBands: eqBands,
      preampDb: preampDb,
      autoEqProfile: autoEqProfile,
      vocalLevel: vocalLevel,
    );
    await _applyLibmpvFilters();
  }

  void setSearchSourceFilter(String sourceFilter) {
    state = state.copyWith(activeSearchSource: sourceFilter);
  }

  void clearRecentSearches() {
    state = state.copyWith(recentSearches: const []);
  }

  /// Multi-source search: Audius API (full-length legal), Cloudflare Worker YouTube API v3,
  /// Cloudflare R2 personal tracks, and iTunes preview fallback.
  Future<void> searchOnlineCatalog(
    String query, {
    String apiBaseUrl = '',
    String sourceFilter = 'Semua',
  }) async {
    final clean = query.trim();
    if (clean.isEmpty) {
      state = state.copyWith(onlineResults: const [], searchingOnline: false);
      return;
    }
    final nextRecent = [
      clean,
      ...state.recentSearches.where((s) => s.toLowerCase() != clean.toLowerCase()),
    ].take(8).toList();

    state = state.copyWith(
      searchingOnline: true,
      activeSearchSource: 'YouTube',
      recentSearches: nextRecent,
    );

    String effectiveQuery = clean;
    // If user pastes a Spotify track/album/playlist URL, resolve title via Spotify public oEmbed
    if (clean.contains('open.spotify.com/')) {
      try {
        final res = await _dio.get(
          'https://open.spotify.com/oembed',
          queryParameters: {'url': clean},
        );
        final raw = res.data is String
            ? jsonDecode(res.data as String) as Map<String, dynamic>?
            : res.data as Map<String, dynamic>?;
        final spTitle = (raw?['title'] as String?)?.trim() ?? '';
        if (spTitle.isNotEmpty) {
          effectiveQuery = '$spTitle official audio';
        }
      } catch (_) {}
    }

    final found = await _searchYoutubeTracks(effectiveQuery, limit: 15);

    if (mounted) {
      state = state.copyWith(onlineResults: found, searchingOnline: false);
    }
  }

  static const List<int> _eqFreqs = [
    31,
    62,
    125,
    250,
    500,
    1000,
    2000,
    4000,
    8000,
    16000
  ];

  List<double> _autoEqOffsets(String profile) {
    switch (profile) {
      case 'TWS':
        return const [1.5, 1.0, 0.0, -0.5, 0.5, 1.0, 1.5, 1.0, 1.5, 1.0];
      case 'IEM':
        return const [0.5, 0.5, 0.0, 0.0, 0.5, 1.0, 0.5, -0.5, 1.0, 1.5];
      case 'Over-Ear':
        return const [1.0, 1.5, 0.5, 0.0, 0.0, 0.5, 1.0, 1.0, 0.5, 0.5];
      case 'Speaker':
        return const [2.0, 1.5, 0.5, -0.5, 0.0, 0.5, 1.0, 1.5, 1.0, 0.5];
      default:
        return const [0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    }
  }

  Future<void> _applyLibmpvFilters() async {
    if (_player == null) return;
    try {
      await _player!.setRate(state.bypassOriginal ? 1.0 : state.speedRate);
      final dynamic platform = _player!.platform;
      if (state.bypassOriginal) {
        await platform.setProperty('af', '');
        return;
      }
      final parts = <String>[];
      if (state.preampDb.abs() > 0.05) {
        parts.add('volume=${state.preampDb.toStringAsFixed(1)}dB');
      }
      final offsets = _autoEqOffsets(state.autoEqProfile);
      for (int i = 0; i < _eqFreqs.length; i++) {
        double g =
            (i < state.eqBands.length ? state.eqBands[i] : 0.0) + offsets[i];
        if (i <= 2) {
          g += state.bassDb * (i == 0 ? 0.55 : (i == 1 ? 0.85 : 0.45));
        }
        if (i <= 2) g -= state.padWarmBright * 1.5;
        if (i >= 7) g += state.padWarmBright * 2.0;
        if (i >= 4 && i <= 6 && state.vocalLevel < 0.99) {
          g -= (1.0 - state.vocalLevel) * 10.0;
        }
        g = g.clamp(-12.0, 12.0);
        if (g.abs() > 0.1) {
          parts.add(
              'equalizer=f=${_eqFreqs[i]}:t=q:w=1.4:g=${g.toStringAsFixed(1)}');
        }
      }
      if (state.roomReverb > 0.05) {
        final decay =
            (state.roomReverb * 0.55).clamp(0.05, 0.6).toStringAsFixed(2);
        parts.add('aecho=0.8:0.88:55:$decay');
      }
      final filter = parts.isEmpty ? '' : 'lavfi=[${parts.join(",")}]';
      await platform.setProperty('af', filter);
    } catch (_) {}
  }

  String _cleanSongQuery(String raw) {
    return raw
        .replaceAll(RegExp(r'\s*[\(\[].*?[\)\]]'), '')
        .replaceAll(RegExp(r'\s*-\s*(Remaster.*|Live.*|Radio.*|Acoustic.*)', caseSensitive: false), '')
        .trim();
  }

  List<LyricLine> _parsePlainLyrics(String plain) {
    final lines = plain
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return List.generate(
      lines.length,
      (i) => LyricLine(
        timestamp: Duration(seconds: i * 4),
        text: lines[i],
      ),
    );
  }

  Future<void> fetchLrclibLyrics(String title, String artist) async {
    state = state.copyWith(loadingLyrics: true);
    final cleanTitle = _cleanSongQuery(title);
    final cleanArtist = _cleanSongQuery(artist);

    // 1. Exact lookup via /api/get
    try {
      final res = await _dio.get(
        'https://lrclib.net/api/get',
        queryParameters: {'track_name': cleanTitle, 'artist_name': cleanArtist},
      );
      if (res.data is Map) {
        final m = res.data as Map<String, dynamic>;
        final synced = m['syncedLyrics'] as String?;
        if (synced != null && synced.isNotEmpty) {
          final parsed = _parseLrc(synced);
          if (parsed.isNotEmpty && mounted) {
            state = state.copyWith(lyrics: parsed, loadingLyrics: false);
            return;
          }
        }
        final plain = m['plainLyrics'] as String?;
        if (plain != null && plain.isNotEmpty && mounted) {
          state = state.copyWith(
            lyrics: _parsePlainLyrics(plain),
            loadingLyrics: false,
          );
          return;
        }
      }
    } catch (_) {}

    // 2. Fuzzy search via /api/search
    try {
      final res = await _dio.get(
        'https://lrclib.net/api/search',
        queryParameters: {'q': '$cleanTitle $cleanArtist'.trim()},
      );
      if (res.data is List && (res.data as List).isNotEmpty) {
        for (final entry in (res.data as List)) {
          if (entry is! Map) continue;
          final synced = entry['syncedLyrics'] as String?;
          if (synced != null && synced.isNotEmpty) {
            final parsed = _parseLrc(synced);
            if (parsed.isNotEmpty && mounted) {
              state = state.copyWith(lyrics: parsed, loadingLyrics: false);
              return;
            }
          }
        }
        final first = (res.data as List).first as Map<String, dynamic>;
        final plain = first['plainLyrics'] as String?;
        if (plain != null && plain.isNotEmpty && mounted) {
          state = state.copyWith(
            lyrics: _parsePlainLyrics(plain),
            loadingLyrics: false,
          );
          return;
        }
      }
    } catch (_) {}

    if (mounted) {
      state = state.copyWith(lyrics: _sampleLyrics, loadingLyrics: false);
    }
  }

  List<LyricLine> _parseLrc(String lrc) {
    final List<LyricLine> out = [];
    final reg = RegExp(r'\[(\d+):(\d+)(?:\.(\d+))?\](.*)');
    int idx = 0;
    for (final line in lrc.split('\n')) {
      final m = reg.firstMatch(line.trim());
      if (m != null) {
        final min = int.tryParse(m.group(1) ?? '0') ?? 0;
        final sec = int.tryParse(m.group(2) ?? '0') ?? 0;
        final text = (m.group(4) ?? '').trim();
        if (text.isNotEmpty) {
          out.add(LyricLine(
            timestamp: Duration(minutes: min, seconds: sec),
            text: text,
            isSecondSinger: idx % 4 == 2,
          ));
          idx++;
        }
      }
    }
    return out;
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    _sleepTimer?.cancel();
    _player?.dispose();
    _yt.close();
    super.dispose();
  }
}

final audioEngineProvider =
    StateNotifierProvider<AudioEngineNotifier, AudioState>(
  (ref) => AudioEngineNotifier(),
);
