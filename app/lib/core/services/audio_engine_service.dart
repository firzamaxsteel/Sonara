import 'dart:async';
import 'dart:convert';
import 'dart:io' show File, Platform;
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' as yte;

import '../auth/auth_provider.dart';
import '../theme/settings_provider.dart';
import 'sonara_vault.dart';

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
      return 'YT Music';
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
  final String? videoId; // Primary audio YouTube ID (backward-compatible)
  final String? audioVideoId; // Studio-duration matched YT Music Topic ID
  final String? mvVideoId; // Official Music Video YouTube ID
  final String? artworkUrl;
  final String? previewUrl;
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
    this.audioVideoId,
    this.mvVideoId,
    this.artworkUrl,
    this.previewUrl,
    this.playCount = 0,
  });

  String? get effectiveAudioId =>
      (audioVideoId != null && audioVideoId!.isNotEmpty)
          ? audioVideoId
          : videoId;

  bool get hasOfficialMv => mvVideoId != null && mvVideoId!.isNotEmpty;

  SonaraTrack copyWith({
    int? playCount,
    TrackSource? source,
    String? videoId,
    String? audioVideoId,
    String? mvVideoId,
    String? artworkUrl,
    String? previewUrl,
    Duration? duration,
  }) {
    return SonaraTrack(
      id: id,
      title: title,
      artist: artist,
      album: album,
      sourcePathOrUrl: sourcePathOrUrl,
      duration: duration ?? this.duration,
      reffStart: reffStart,
      accentHex: accentHex,
      isLocalFile: isLocalFile,
      source: source ?? this.source,
      videoId: videoId ?? this.videoId,
      audioVideoId: audioVideoId ?? this.audioVideoId,
      mvVideoId: mvVideoId ?? this.mvVideoId,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      previewUrl: previewUrl ?? this.previewUrl,
      playCount: playCount ?? this.playCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'sourcePathOrUrl': sourcePathOrUrl,
        'durationMs': duration.inMilliseconds,
        'reffStartMs': reffStart.inMilliseconds,
        'accentHex': accentHex,
        'isLocalFile': isLocalFile,
        'source': source.name,
        'videoId': videoId,
        'audioVideoId': audioVideoId,
        'mvVideoId': mvVideoId,
        'artworkUrl': artworkUrl,
        'previewUrl': previewUrl,
        'playCount': playCount,
      };

  factory SonaraTrack.fromJson(Map<String, dynamic> m) {
    final srcName = (m['source'] as String?) ?? 'audius';
    final src = TrackSource.values.firstWhere(
      (e) => e.name == srcName,
      orElse: () => TrackSource.audius,
    );
    return SonaraTrack(
      id: m['id'] as String? ?? '',
      title: m['title'] as String? ?? 'Tanpa Judul',
      artist: m['artist'] as String? ?? 'Artis',
      album: m['album'] as String? ?? '',
      sourcePathOrUrl: m['sourcePathOrUrl'] as String? ?? '',
      duration: Duration(milliseconds: (m['durationMs'] as num?)?.toInt() ?? 0),
      reffStart: Duration(milliseconds: (m['reffStartMs'] as num?)?.toInt() ?? 45000),
      accentHex: (m['accentHex'] as num?)?.toInt() ?? 0xFFFA2D48,
      isLocalFile: m['isLocalFile'] as bool? ?? false,
      source: src,
      videoId: m['videoId'] as String?,
      audioVideoId: m['audioVideoId'] as String?,
      mvVideoId: m['mvVideoId'] as String?,
      artworkUrl: m['artworkUrl'] as String?,
      previewUrl: m['previewUrl'] as String?,
      playCount: (m['playCount'] as num?)?.toInt() ?? 0,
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'accentHex': accentHex,
        'trackIds': trackIds,
      };

  factory SonaraPlaylist.fromJson(Map<String, dynamic> m) => SonaraPlaylist(
        id: m['id'] as String? ?? '',
        name: m['name'] as String? ?? 'Playlist',
        accentHex: (m['accentHex'] as num?)?.toInt() ?? 0xFFFA2D48,
        trackIds: ((m['trackIds'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class LyricWord {
  final Duration timestamp;
  final String text;

  const LyricWord({required this.timestamp, required this.text});
}

class LyricLine {
  final Duration timestamp;
  final String text;
  final String? translation;
  final List<LyricWord> words;
  final bool isSecondSinger;

  const LyricLine({
    required this.timestamp,
    required this.text,
    this.translation,
    this.words = const [],
    this.isSecondSinger = false,
  });

  LyricLine copyWith({String? translation}) {
    return LyricLine(
      timestamp: timestamp,
      text: text,
      translation: translation ?? this.translation,
      words: words,
      isSecondSinger: isSecondSinger,
    );
  }
}

class SpotifyImportResult {
  final String collectionTitle;
  final String kind; // 'track' | 'playlist' | 'album'
  final List<SonaraTrack> tracks;

  const SpotifyImportResult({
    required this.collectionTitle,
    required this.kind,
    required this.tracks,
  });
}

class _StreamCandidate {
  final String url;
  final Map<String, String> httpHeaders;
  final int bitrateKbps;
  final String codec;
  final bool isPreview;
  final bool isLocal;

  const _StreamCandidate({
    required this.url,
    this.httpHeaders = const {},
    this.bitrateKbps = 128,
    this.codec = 'AAC',
    this.isPreview = false,
    this.isLocal = false,
  });
}

class AudioState {
  final bool isInitialized;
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
  final bool loadingMv;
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
  final String activeSearchSource; // 'Semua' | 'Spotify' | 'YouTube' | 'Audius'
  final bool isBuffering;
  final String? playbackError;
  final String? playbackNotice;
  final bool isPlayingPreview;
  final String activeStreamCodec;
  final List<int> hourlyHistogram;
  final List<String> syncedYoutubeUrls;
  final List<String> syncedSpotifyUrls;
  final List<LyricLine> lyrics;
  final bool loadingLyrics;
  final String lyricsSource; // 'LRCLIB' | 'YouTube CC' | ''
  final int lyricsOffsetMs;
  final int lyricsSizeIndex; // 0: Kecil, 1: Sedang, 2: Besar
  final List<int> weeklyMinutes; // 7 hari (Sen..Min)

  const AudioState({
    this.isInitialized = false,
    this.library = const [],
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
    this.isBuffering = false,
    this.playbackError,
    this.playbackNotice,
    this.isPlayingPreview = false,
    this.activeStreamCodec = '',
    this.hourlyHistogram = const [
      0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
      0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    ],
    this.syncedYoutubeUrls = const [],
    this.syncedSpotifyUrls = const [],
    this.loadingMv = false,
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
    this.lyricsSource = '',
    this.lyricsOffsetMs = 0,
    this.lyricsSizeIndex = 1,
    this.weeklyMinutes = const [0, 0, 0, 0, 0, 0, 0],
  });

  int get totalWeeklyMinutes =>
      weeklyMinutes.fold<int>(0, (sum, m) => sum + m);

  bool isFavorite(String id) => favoriteIds.contains(id);

  AudioState copyWith({
    bool? isInitialized,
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
    bool? isBuffering,
    String? playbackError,
    bool clearPlaybackError = false,
    String? playbackNotice,
    bool clearPlaybackNotice = false,
    bool? isPlayingPreview,
    String? activeStreamCodec,
    List<int>? hourlyHistogram,
    List<String>? syncedYoutubeUrls,
    List<String>? syncedSpotifyUrls,
    bool? loadingMv,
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
    String? lyricsSource,
    int? lyricsOffsetMs,
    int? lyricsSizeIndex,
    List<int>? weeklyMinutes,
  }) {
    return AudioState(
      isInitialized: isInitialized ?? this.isInitialized,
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
      isBuffering: isBuffering ?? this.isBuffering,
      playbackError:
          clearPlaybackError ? null : (playbackError ?? this.playbackError),
      playbackNotice:
          clearPlaybackNotice ? null : (playbackNotice ?? this.playbackNotice),
      isPlayingPreview: isPlayingPreview ?? this.isPlayingPreview,
      activeStreamCodec: activeStreamCodec ?? this.activeStreamCodec,
      hourlyHistogram: hourlyHistogram ?? this.hourlyHistogram,
      syncedYoutubeUrls: syncedYoutubeUrls ?? this.syncedYoutubeUrls,
      syncedSpotifyUrls: syncedSpotifyUrls ?? this.syncedSpotifyUrls,
      loadingMv: loadingMv ?? this.loadingMv,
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
      lyricsSource: lyricsSource ?? this.lyricsSource,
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

const List<int> _kSonaraTrackAccents = [
  0xFFFA2D48,
  0xFFFF7A1A,
  0xFF169E74,
  0xFF4B2A8C,
  0xFF2563EB,
  0xFFE11D48,
];

/// Parses LRC & Enhanced Word-LRC timestamps with millisecond precision.
List<LyricLine> parseSonaraLrc(String lrc) {
  final List<LyricLine> out = [];
  final lineReg = RegExp(r'^\[(\d+):(\d+)(?:[\.:](\d+))?\](.*)$');
  final wordReg = RegExp(r'<(\d+):(\d+)(?:[\.:](\d+))?>([^<]+)');

  int toMs(String? fracRaw) {
    if (fracRaw == null || fracRaw.isEmpty) return 0;
    if (fracRaw.length == 1) return (int.tryParse(fracRaw) ?? 0) * 100;
    if (fracRaw.length == 2) return (int.tryParse(fracRaw) ?? 0) * 10;
    return int.tryParse(fracRaw.substring(0, 3)) ?? 0;
  }

  for (final rawLine in lrc.split('\n')) {
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty) continue;
    final m = lineReg.firstMatch(trimmed);
    if (m == null) continue;

    final min = int.tryParse(m.group(1) ?? '0') ?? 0;
    final sec = int.tryParse(m.group(2) ?? '0') ?? 0;
    final ms = toMs(m.group(3));
    String body = (m.group(4) ?? '').trim();
    if (body.isEmpty) continue;

    bool secondSinger = false;
    if (body.startsWith('v2:') ||
        body.startsWith('[2]') ||
        body.toLowerCase().startsWith('duet:')) {
      secondSinger = true;
      body = body.replaceFirst(
        RegExp(r'^(v2:|\[2\]|duet:)\s*', caseSensitive: false),
        '',
      );
    }

    final words = <LyricWord>[];
    final wordMatches = wordReg.allMatches(body).toList();
    if (wordMatches.isNotEmpty) {
      for (final wm in wordMatches) {
        final wMin = int.tryParse(wm.group(1) ?? '0') ?? 0;
        final wSec = int.tryParse(wm.group(2) ?? '0') ?? 0;
        final wMs = toMs(wm.group(3));
        final wText = (wm.group(4) ?? '').trim();
        if (wText.isNotEmpty) {
          words.add(LyricWord(
            timestamp: Duration(
              minutes: wMin,
              seconds: wSec,
              milliseconds: wMs,
            ),
            text: wText,
          ));
        }
      }
      body = body
          .replaceAll(RegExp(r'<\d+:\d+(?:[\.:]\d+)?>'), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }

    if (body.isEmpty) continue;
    out.add(LyricLine(
      timestamp: Duration(minutes: min, seconds: sec, milliseconds: ms),
      text: body,
      words: words,
      isSecondSinger: secondSinger,
    ));
  }
  return out;
}


/// Cleans and normalizes song title & artist to match YT Music, Spotify,
/// and Apple Music standards (strips Official Video/Audio tags, channel
/// suffixes like "- Topic" / "VEVO", and splits "Artist - Title" pairs).
({String title, String artist}) normalizeSonaraMetadata(
  String rawTitle,
  String rawAuthor,
) {
  String artist = rawAuthor
      .replaceAll(RegExp(r'\s*-\s*Topic$', caseSensitive: false), '')
      .replaceAll(RegExp(r'\s*VEVO$', caseSensitive: false), '')
      .replaceAll(
        RegExp(
          r'\s+(Official|Music|Channel|Records|Entertainment)$',
          caseSensitive: false,
        ),
        '',
      )
      .trim();

  String title = rawTitle
      .replaceAll(
        RegExp(
          r'\s*[\(\[]\s*(official\s*(music\s*)?(video|audio|lyric\s*video|visualizer|mv|m/v)|lyrics?|lirik|video\s*lirik|audio\s*only|hd|4k|hq|mv|m/v|color\s*coded|full\s*audio)\s*[\)\]]',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAll(
        RegExp(
          r'\s*\|\s*(official\s*(music\s*)?(video|audio|mv)|lyrics?|lirik|video\s*klip).*$',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAll(
        RegExp(
          r'\s+(official\s*(music\s*)?(video|audio|mv)|m/v)$',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAll(RegExp(r'#\S+'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  // Split "Artist - Song Title" / "Artist — Song Title" cleanly
  final sepMatch = RegExp(r'^(.{2,48}?)\s+[-–—]\s+(.{2,})$').firstMatch(title);
  if (sepMatch != null) {
    final left = sepMatch.group(1)!.trim();
    final right = sepMatch.group(2)!.trim();
    final leftLower = left.toLowerCase();
    final artistLower = artist.toLowerCase();
    final isGenericChannel = artistLower.isEmpty ||
        artistLower.contains('records') ||
        artistLower.contains('musik') ||
        artistLower.contains('music') ||
        artistLower.contains('lyrics') ||
        artistLower.contains('lirik') ||
        artistLower.contains('tv') ||
        artistLower.contains('channel') ||
        artistLower.contains('indie') ||
        artistLower.contains('vibes') ||
        artistLower == 'file lokal' ||
        leftLower.contains(artistLower) ||
        artistLower.contains(leftLower);
    if (isGenericChannel && right.isNotEmpty) {
      artist = left;
      title = right;
    }
  }

  // Standardize "ft." / "Ft." / "FEAT." -> "feat." (Apple Music / Spotify style)
  title = title
      .replaceAll(RegExp(r'\b(ft\.?|feat\.?)\s+', caseSensitive: false), 'feat. ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  artist = artist
      .replaceAll(RegExp(r'\b(ft\.?|feat\.?)\s+', caseSensitive: false), ', ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  if (title.isEmpty) {
    title = rawTitle.trim();
  }
  if (artist.isEmpty) {
    artist = rawAuthor.trim().isNotEmpty ? rawAuthor.trim() : 'Artis';
  }
  return (title: title, artist: artist);
}

class AudioEngineNotifier extends StateNotifier<AudioState> {
  final Ref? _ref;
  Player? _player;
  VideoController? _videoController;
  Timer? _simTimer;
  Timer? _sleepTimer;
  bool _hasLoadedMedia = false;

  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 10),
  ));
  final yte.YoutubeExplode _yt = yte.YoutubeExplode();

  final Map<String, List<_StreamCandidate>> _ytAudioUrlCache = {};
  final Map<String, String> _ytMvUrlCache = {};
  final Map<String, ({String? audioId, String? mvId})> _dualIdMemoryCache = {};
  List<_StreamCandidate> _activeCandidates = const [];
  int _activeCandidateIdx = 0;
  String? _activePlaybackTrackId;
  int _playbackSessionId = 0;
  Timer? _stallWatchdog;
  Timer? _persistDebounce;
  int _playedSecondsBuffer = 0;
  Duration _lastTickPosition = Duration.zero;
  String _loadedUserId = '';

  static const Map<String, String> _iosClientHeaders = {
    'User-Agent': 'com.google.ios.youtube/19.29.1 (iPhone16,2; U; CPU iOS 17_5_1 like Mac OS X;)',
    'Accept': '*/*',
  };

  static const Map<String, String> _androidVrHeaders = {
    'User-Agent': 'com.google.android.apps.youtube.vr.oculus/1.56.21 (Linux; U; Android 12L; eureka-user Build/SQ3A.220605.009.A1) gzip',
    'Accept': '*/*',
  };

  static const Map<String, String> _safariClientHeaders = {
    'User-Agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 14_5) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15',
    'Accept': '*/*',
  };

  static const Map<String, String> _tvClientHeaders = {
    'User-Agent': 'Mozilla/5.0 (ChromiumStylePlatform) Cobalt/Version',
    'Accept': '*/*',
  };

  static const Map<String, String> _streamHttpHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36',
    'Accept': '*/*',
  };

  VideoController? get videoController => _videoController;

  AudioEngineNotifier([this._ref]) : super(const AudioState()) {
    _initPlayer();
    unawaited(_restoreFromVault());
  }

  String get _currentUserId {
    try {
      return _ref?.read(authProvider).session.userId ?? 'guest_local';
    } catch (_) {
      return 'guest_local';
    }
  }

  Future<void> reloadForUser(String userId) async {
    if (_loadedUserId == userId && state.isInitialized) return;
    await _restoreFromVault(overrideUserId: userId);
  }

  Future<void> _restoreFromVault({String? overrideUserId}) async {
    final uid = overrideUserId ?? _currentUserId;
    _loadedUserId = uid;
    try {
      final raw = await SonaraVault.readUserJson(uid, 'music.json');
      if (raw is Map<String, dynamic> && mounted) {
        final lib = ((raw['library'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(SonaraTrack.fromJson)
            .toList();
        final pls = ((raw['playlists'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(SonaraPlaylist.fromJson)
            .toList();
        final favs = ((raw['favoriteIds'] as List?) ?? const [])
            .map((e) => e.toString())
            .toSet();
        final searches = ((raw['recentSearches'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList();
        final weeklyRaw = ((raw['weeklyMinutes'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList();
        final weekly = weeklyRaw.length == 7 ? weeklyRaw : const [0, 0, 0, 0, 0, 0, 0];
        final hourlyRaw = ((raw['hourlyHistogram'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList();
        final hourly = hourlyRaw.length == 24 ? hourlyRaw : List<int>.filled(24, 0);
        final ytUrls = ((raw['syncedYoutubeUrls'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList();
        final spUrls = ((raw['syncedSpotifyUrls'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList();

        SonaraTrack? lastTrack;
        final lastId = raw['lastTrackId'] as String?;
        if (lastId != null && lastId.isNotEmpty) {
          for (final t in lib) {
            if (t.id == lastId) {
              lastTrack = t;
              break;
            }
          }
        }
        final lastPosMs = (raw['lastPositionMs'] as num?)?.toInt() ?? 0;

        state = state.copyWith(
          isInitialized: true,
          library: lib,
          queue: lib,
          playlists: pls,
          favoriteIds: favs,
          recentSearches: searches,
          weeklyMinutes: weekly,
          hourlyHistogram: hourly,
          syncedYoutubeUrls: ytUrls,
          syncedSpotifyUrls: spUrls,
          currentTrack: lastTrack,
          position: Duration(milliseconds: lastPosMs),
          duration: lastTrack?.duration ?? state.duration,
        );
        return;
      }
    } catch (_) {}
    if (mounted) {
      state = state.copyWith(isInitialized: true);
    }
  }

  void _scheduleVaultSave() {
    _persistDebounce?.cancel();
    _persistDebounce = Timer(const Duration(milliseconds: 300), () {
      unawaited(_persistToVault());
    });
  }

  Future<void> _persistToVault() async {
    final uid = _loadedUserId.isNotEmpty ? _loadedUserId : _currentUserId;
    try {
      await SonaraVault.writeUserJson(uid, 'music.json', {
        'library': state.library.map((e) => e.toJson()).toList(),
        'playlists': state.playlists.map((e) => e.toJson()).toList(),
        'favoriteIds': state.favoriteIds.toList(),
        'recentSearches': state.recentSearches,
        'weeklyMinutes': state.weeklyMinutes,
        'hourlyHistogram': state.hourlyHistogram,
        'syncedYoutubeUrls': state.syncedYoutubeUrls,
        'syncedSpotifyUrls': state.syncedSpotifyUrls,
        'lastTrackId': state.currentTrack?.id ?? '',
        'lastPositionMs': state.position.inMilliseconds,
      });
    } catch (_) {}
  }

  String get _apiBaseUrl {
    try {
      return _ref?.read(sonaraSettingsProvider).apiBaseUrl.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  String _trackKey(String title, String artist) {
    return '${artist}__$title'
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  // ===========================================================================
  // 1. CLEAN METADATA CATALOG (Spotify / Worker -> iTunes HD -> YT Music)
  // ===========================================================================

  Future<List<SonaraTrack>> _searchCleanCatalog(
    String query, {
    String apiBaseUrl = '',
    int limit = 14,
  }) async {
    final base = (apiBaseUrl.isNotEmpty ? apiBaseUrl : _apiBaseUrl)
        .replaceAll(RegExp(r'/+$'), '');

    // Tier 1: Cloudflare Worker (/api/music/catalog/search -> Spotify Web API)
    if (base.isNotEmpty) {
      try {
        final res = await _dio.get(
          '$base/api/music/catalog/search',
          queryParameters: {'q': query, 'limit': limit},
        );
        final data = res.data is Map ? res.data as Map : null;
        final items = (data?['items'] as List?) ?? const [];
        if (items.isNotEmpty) {
          return List.generate(items.length, (i) {
            final m = items[i] as Map;
            final durMs = (m['durationMs'] as num?)?.toInt() ?? 200000;
            final dur = Duration(milliseconds: durMs);
            final isSp = m['source'] == 'spotify';
            return SonaraTrack(
              id: m['id']?.toString() ?? 'cat_$i',
              title: m['title']?.toString() ?? query,
              artist: m['artist']?.toString() ?? 'Sonara',
              album: m['album']?.toString() ?? 'Single',
              sourcePathOrUrl: '',
              duration: dur,
              reffStart: Duration(seconds: (dur.inSeconds * 0.28).round()),
              accentHex: _kSonaraTrackAccents[i % _kSonaraTrackAccents.length],
              source: isSp ? TrackSource.spotify : TrackSource.youtube,
              artworkUrl: m['artworkUrl']?.toString(),
              playCount: (limit - i).clamp(1, limit),
            );
          });
        }
      } catch (_) {}
    }

    // Tier 2: Direct Apple iTunes Search API (Square 600x600 HD covers & exact studio duration)
    try {
      final res = await _dio.get(
        'https://itunes.apple.com/search',
        queryParameters: {
          'term': query,
          'entity': 'song',
          'country': 'ID',
          'limit': limit,
        },
      );
      final raw = res.data is String
          ? jsonDecode(res.data as String) as Map<String, dynamic>
          : res.data as Map<String, dynamic>;
      final results = (raw['results'] as List?) ?? const [];
      if (results.isNotEmpty) {
        final out = <SonaraTrack>[];
        for (int i = 0; i < results.length; i++) {
          final r = results[i] as Map;
          final title = (r['trackName'] as String?)?.trim() ?? '';
          final artist = (r['artistName'] as String?)?.trim() ?? '';
          if (title.isEmpty || artist.isEmpty) continue;
          final durMs = (r['trackTimeMillis'] as num?)?.toInt() ?? 200000;
          final dur = Duration(milliseconds: durMs);
          final norm = normalizeSonaraMetadata(title, artist);
          final art = ((r['artworkUrl100'] as String?) ?? '')
              .replaceAll('100x100bb', '600x600bb');
          final prev = (r['previewUrl'] as String?)?.trim() ?? '';
          out.add(SonaraTrack(
            id: 'cat_${r['trackId'] ?? '${DateTime.now().millisecondsSinceEpoch}_$i'}',
            title: norm.title,
            artist: norm.artist,
            album: (r['collectionName'] as String?)?.trim() ?? 'Single',
            sourcePathOrUrl: '',
            duration: dur,
            reffStart: Duration(seconds: (dur.inSeconds * 0.28).round()),
            accentHex:
                _kSonaraTrackAccents[out.length % _kSonaraTrackAccents.length],
            source: TrackSource.spotify,
            artworkUrl: art.isNotEmpty ? art : null,
            previewUrl: prev.isNotEmpty ? prev : null,
            playCount: (limit - out.length).clamp(1, limit),
          ));
        }
        if (out.isNotEmpty) return out;
      }
    } catch (_) {}

    // Tier 3: Direct YouTube Music search fallback (covers indie/covers/remixes)
    return _searchYoutubeTracks(query, limit: limit);
  }

  /// Imports a Spotify Track, Album, or Playlist link into Sonara with clean metadata.
  Future<SpotifyImportResult?> importSpotifyCollection(
    String spotifyUrl, {
    String apiBaseUrl = '',
  }) async {
    final cleanUrl = spotifyUrl.trim();
    final match = RegExp(
      r'open\.spotify\.com/(?:intl-[a-z]+/)?(track|playlist|album)/([A-Za-z0-9]+)',
      caseSensitive: false,
    ).firstMatch(cleanUrl);
    if (match == null) return null;

    final kind = match.group(1)!.toLowerCase();
    final spId = match.group(2)!;
    final base = (apiBaseUrl.isNotEmpty ? apiBaseUrl : _apiBaseUrl)
        .replaceAll(RegExp(r'/+$'), '');

    List<SonaraTrack> parsedTracks = [];
    String collectionTitle = 'Koleksi Spotify';

    // Tier 1: Backend Cloudflare Worker importer
    if (base.isNotEmpty) {
      try {
        final res = await _dio.get(
          '$base/api/music/spotify/import',
          queryParameters: {'url': cleanUrl},
        );
        final data = res.data is Map ? res.data as Map : null;
        final items = (data?['items'] as List?) ?? const [];
        collectionTitle =
            data?['collectionTitle']?.toString() ?? collectionTitle;
        for (int i = 0; i < items.length; i++) {
          final m = items[i] as Map;
          final durMs = (m['durationMs'] as num?)?.toInt() ?? 200000;
          final dur = Duration(milliseconds: durMs);
          parsedTracks.add(SonaraTrack(
            id: m['id']?.toString() ?? 'sp_${spId}_$i',
            title: m['title']?.toString() ?? 'Track ${i + 1}',
            artist: m['artist']?.toString() ?? 'Spotify',
            album: m['album']?.toString() ?? collectionTitle,
            sourcePathOrUrl: '',
            duration: dur,
            reffStart: Duration(seconds: (dur.inSeconds * 0.28).round()),
            accentHex:
                _kSonaraTrackAccents[i % _kSonaraTrackAccents.length],
            source: TrackSource.spotify,
            artworkUrl: m['artworkUrl']?.toString(),
          ));
        }
      } catch (_) {}
    }

    // Tier 2: Direct Spotify Public Embed JSON extraction (works without backend!)
    if (parsedTracks.isEmpty) {
      try {
        final res = await _dio.get<String>(
          'https://open.spotify.com/embed/$kind/$spId',
          options: Options(responseType: ResponseType.plain),
        );
        final html = res.data ?? '';
        final scriptMatch = RegExp(
          r'<script id="__NEXT_DATA__" type="application/json">([\s\S]*?)</script>',
        ).firstMatch(html);
        if (scriptMatch != null) {
          final root = jsonDecode(scriptMatch.group(1)!) as Map<String, dynamic>;
          final entity = (((root['props'] as Map?)?['pageProps'] as Map?)?['state']
                  as Map?)?['data']?['entity'] as Map?;
          if (entity != null) {
            collectionTitle = (entity['name'] ?? entity['title'] ?? collectionTitle)
                .toString();
            final coverSources =
                ((entity['coverArt'] as Map?)?['sources'] as List?) ??
                    ((entity['visualIdentity'] as Map?)?['image'] as List?) ??
                    const [];
            final coverUrl = coverSources.isNotEmpty
                ? (coverSources.first as Map)['url']?.toString()
                : null;
            final trackList = (entity['trackList'] as List?) ?? const [];
            if (trackList.isNotEmpty) {
              for (int i = 0; i < trackList.length && i < 50; i++) {
                final tr = trackList[i] as Map;
                final durMs = (tr['duration'] as num?)?.toInt() ?? 200000;
                final dur = Duration(milliseconds: durMs);
                final uri = tr['uri']?.toString() ?? '';
                final tid = uri.contains(':') ? uri.split(':').last : '${spId}_$i';
                parsedTracks.add(SonaraTrack(
                  id: 'sp_$tid',
                  title: tr['title']?.toString() ?? 'Track ${i + 1}',
                  artist: (tr['subtitle']?.toString() ?? 'Spotify')
                      .replaceAll('\u00A0', ' '),
                  album: collectionTitle,
                  sourcePathOrUrl: '',
                  duration: dur,
                  reffStart: Duration(seconds: (dur.inSeconds * 0.28).round()),
                  accentHex:
                      _kSonaraTrackAccents[i % _kSonaraTrackAccents.length],
                  source: TrackSource.spotify,
                  artworkUrl: coverUrl,
                ));
              }
            } else if (entity['title'] != null) {
              final durMs = (entity['duration'] as num?)?.toInt() ?? 200000;
              final dur = Duration(milliseconds: durMs);
              parsedTracks.add(SonaraTrack(
                id: 'sp_$spId',
                title: entity['title'].toString(),
                artist: (entity['subtitle']?.toString() ?? 'Spotify')
                    .replaceAll('\u00A0', ' '),
                album: 'Spotify',
                sourcePathOrUrl: '',
                duration: dur,
                reffStart: Duration(seconds: (dur.inSeconds * 0.28).round()),
                accentHex: _kSonaraTrackAccents.first,
                source: TrackSource.spotify,
                artworkUrl: coverUrl,
              ));
            }
          }
        }
      } catch (_) {}
    }

    // Tier 3: Spotify oEmbed + iTunes metadata enrichment fallback
    if (parsedTracks.isEmpty) {
      try {
        final res = await _dio.get(
          'https://open.spotify.com/oembed',
          queryParameters: {'url': cleanUrl},
        );
        final raw = res.data is String
            ? jsonDecode(res.data as String) as Map<String, dynamic>?
            : res.data as Map<String, dynamic>?;
        final spTitle = (raw?['title'] as String?)?.trim() ?? '';
        if (spTitle.isNotEmpty) {
          collectionTitle = spTitle;
          parsedTracks = await _searchCleanCatalog(
            spTitle,
            apiBaseUrl: base,
            limit: kind == 'track' ? 1 : 10,
          );
        }
      } catch (_) {}
    }

    if (parsedTracks.isEmpty || !mounted) return null;

    // Merge imported tracks into library (deduplicating by id)
    final existingIds = state.library.map((t) => t.id).toSet();
    final newTracks =
        parsedTracks.where((t) => !existingIds.contains(t.id)).toList();
    final mergedLibrary = [...newTracks, ...state.library];

    List<SonaraPlaylist> updatedPlaylists = state.playlists;
    if (kind == 'playlist' || kind == 'album') {
      final plId = 'pl_sp_$spId';
      final pl = SonaraPlaylist(
        id: plId,
        name: collectionTitle,
        accentHex: 0xFF1DB954,
        trackIds: parsedTracks.map((t) => t.id).toList(),
      );
      updatedPlaylists = [
        pl,
        ...state.playlists.where((p) => p.id != plId),
      ];
    }

    state = state.copyWith(
      library: mergedLibrary,
      playlists: updatedPlaylists,
      onlineResults: parsedTracks,
      searchingOnline: false,
    );

    return SpotifyImportResult(
      collectionTitle: collectionTitle,
      kind: kind,
      tracks: parsedTracks,
    );
  }

  Future<List<SonaraTrack>> _searchAudiusTracks(
    String query, {
    int limit = 12,
  }) async {
    try {
      final res = await _dio.get(
        'https://api.audius.co/v1/tracks/search',
        queryParameters: {'query': query, 'app_name': 'Sonara'},
      );
      final data = res.data is Map ? (res.data as Map)['data'] as List? : null;
      if (data == null || data.isEmpty) return const [];
      final out = <SonaraTrack>[];
      for (int i = 0; i < data.length && out.length < limit; i++) {
        final item = data[i] as Map;
        final id = item['id']?.toString() ?? '';
        final title = item['title']?.toString() ?? '';
        if (id.isEmpty || title.isEmpty) continue;
        final user = item['user'] as Map?;
        final art = item['artwork'] as Map?;
        final durSec = (item['duration'] as num?)?.toInt() ?? 180;
        final dur = Duration(seconds: durSec);
        out.add(SonaraTrack(
          id: 'aud_$id',
          title: title,
          artist: user?['name']?.toString() ?? 'Audius Artist',
          album: item['genre']?.toString() ?? 'Audius',
          sourcePathOrUrl:
              'https://api.audius.co/v1/tracks/$id/stream?app_name=Sonara',
          duration: dur,
          reffStart: Duration(seconds: (durSec * 0.28).round()),
          accentHex:
              _kSonaraTrackAccents[out.length % _kSonaraTrackAccents.length],
          source: TrackSource.audius,
          artworkUrl:
              (art?['480x480'] ?? art?['1000x1000'] ?? art?['150x150'])
                  ?.toString(),
        ));
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<List<SonaraTrack>> _searchYoutubeTracks(
    String query, {
    int limit = 12,
  }) async {
    final out = <SonaraTrack>[];
    final seen = <String>{};
    try {
      final results = await _yt.search.search(query);
      for (final v in results) {
        if (out.length >= limit) break;
        final vid = v.id.value;
        if (vid.isEmpty || !seen.add(vid)) continue;
        final dur = v.duration ?? const Duration(minutes: 3, seconds: 30);
        if (dur.inSeconds < 45 || dur.inMinutes > 15) continue;
        final norm = normalizeSonaraMetadata(v.title, v.author);
        final cleanTitle = norm.title;
        final cleanArtist = norm.artist;
        final isOfficialMv = RegExp(
          r'official\s*(music\s*)?(video|mv)',
          caseSensitive: false,
        ).hasMatch(v.title);
        out.add(SonaraTrack(
          id: 'yt_$vid',
          title: cleanTitle.isNotEmpty ? cleanTitle : v.title,
          artist: cleanArtist.isNotEmpty ? cleanArtist : v.author,
          album: v.author.toLowerCase().endsWith('- topic')
              ? 'YT Music'
              : 'YouTube',
          sourcePathOrUrl: 'https://www.youtube.com/watch?v=$vid',
          duration: dur,
          reffStart: Duration(seconds: (dur.inSeconds * 0.28).round()),
          accentHex:
              _kSonaraTrackAccents[out.length % _kSonaraTrackAccents.length],
          source: TrackSource.youtube,
          videoId: vid,
          audioVideoId: isOfficialMv ? null : vid,
          mvVideoId: isOfficialMv ? vid : null,
          artworkUrl: v.thumbnails.highResUrl,
          playCount: (limit - out.length).clamp(1, limit),
        ));
      }
    } catch (_) {}
    return out;
  }

  // ===========================================================================
  // 2. DUAL-STREAM RESOLUTION: YT MUSIC AUDIO (TOPIC ±3s) vs OFFICIAL MV
  // ===========================================================================

  /// Finds the studio-duration matched YT Music Topic audio ID so LRCLIB
  /// timestamps stay synced within ±1-2 seconds.
  Future<String?> _resolveBestAudioVideoId(SonaraTrack track) async {
    if (track.audioVideoId != null && track.audioVideoId!.isNotEmpty) {
      return track.audioVideoId;
    }
    final key = _trackKey(track.title, track.artist);
    final mem = _dualIdMemoryCache[key];
    if (mem?.audioId != null && mem!.audioId!.isNotEmpty) {
      return mem.audioId;
    }

    // Check backend Neon DB cache if configured
    final cached = await _readBackendStreamCache(track);
    if (cached?.audioId != null && cached!.audioId!.isNotEmpty) {
      return cached.audioId;
    }

    if (track.videoId != null &&
        track.videoId!.isNotEmpty &&
        track.mvVideoId != track.videoId) {
      return track.videoId;
    }

    try {
      final results = await _yt.search
          .search('${track.artist} - ${track.title} official audio');
      String? bestVid;
      int bestScore = -999999;
      final targetSec = track.duration.inSeconds;

      for (final v in results.take(8)) {
        final vid = v.id.value;
        if (vid.isEmpty) continue;
        final durSec = v.duration?.inSeconds ?? targetSec;
        if (durSec < 45 || durSec > 900) continue;

        final lowerTitle = v.title.toLowerCase();
        final lowerAuthor = v.author.toLowerCase();
        int score = 0;

        // Strongly reward YT Music auto-generated Topic tracks & close studio duration
        if (lowerAuthor.endsWith('- topic')) score += 65;
        if (lowerTitle.contains('official audio') ||
            lowerTitle.contains('audio')) {
          score += 30;
        }
        if (lowerTitle.contains('music video') ||
            lowerTitle.contains('official video') ||
            lowerTitle.contains(' mv')) {
          score -= 35; // Avoid MV intros in Audio mode
        }
        if (lowerTitle.contains('karaoke') ||
            lowerTitle.contains('cover') ||
            lowerTitle.contains('live at')) {
          score -= 80;
        }

        if (targetSec > 0) {
          final diff = (durSec - targetSec).abs();
          if (diff <= 3) {
            score += 70;
          } else if (diff <= 8) {
            score += 35;
          } else {
            score -= min(120, diff * 2);
          }
        }

        if (score > bestScore) {
          bestScore = score;
          bestVid = vid;
        }
      }

      if (bestVid != null) {
        final prev = _dualIdMemoryCache[key];
        _dualIdMemoryCache[key] = (audioId: bestVid, mvId: prev?.mvId);
        _updateTrackInState(track.id, audioVideoId: bestVid);
        unawaited(_writeBackendStreamCache(track, audioId: bestVid));
      }
      return bestVid;
    } catch (_) {
      return track.videoId;
    }
  }

  /// Finds the Official Music Video (MV) YouTube ID for inline 16:9 MV playback.
  Future<String?> _resolveOfficialMvVideoId(SonaraTrack track) async {
    if (track.mvVideoId != null && track.mvVideoId!.isNotEmpty) {
      return track.mvVideoId;
    }
    final key = _trackKey(track.title, track.artist);
    final mem = _dualIdMemoryCache[key];
    if (mem?.mvId != null && mem!.mvId!.isNotEmpty) {
      return mem.mvId;
    }

    final cached = await _readBackendStreamCache(track);
    if (cached?.mvId != null && cached!.mvId!.isNotEmpty) {
      return cached.mvId;
    }

    try {
      final results = await _yt.search
          .search('${track.artist} ${track.title} official music video');
      String? bestVid;
      int bestScore = -999999;

      for (final v in results.take(8)) {
        final vid = v.id.value;
        if (vid.isEmpty) continue;
        final durSec = v.duration?.inSeconds ?? 210;
        if (durSec < 60 || durSec > 960) continue;

        final lowerTitle = v.title.toLowerCase();
        final lowerAuthor = v.author.toLowerCase();
        int score = 0;

        if (lowerAuthor.endsWith('- topic')) {
          score -= 90; // Topic videos are static square art, not MVs!
        }
        if (lowerAuthor.contains('vevo') ||
            lowerAuthor.contains(track.artist.toLowerCase().split(',').first.trim())) {
          score += 45;
        }
        if (lowerTitle.contains('official music video') ||
            lowerTitle.contains('official mv') ||
            lowerTitle.contains('official video') ||
            lowerTitle.contains('music video')) {
          score += 70;
        } else if (lowerTitle.contains('visualizer') ||
            lowerTitle.contains('lyric video')) {
          score += 20;
        }
        if (lowerTitle.contains('reaction') ||
            lowerTitle.contains('karaoke') ||
            lowerTitle.contains('teaser')) {
          score -= 90;
        }

        if (score > bestScore) {
          bestScore = score;
          bestVid = vid;
        }
      }

      if (bestVid != null) {
        final prev = _dualIdMemoryCache[key];
        _dualIdMemoryCache[key] = (audioId: prev?.audioId, mvId: bestVid);
        _updateTrackInState(track.id, mvVideoId: bestVid);
        unawaited(_writeBackendStreamCache(track, mvId: bestVid));
      }
      return bestVid;
    } catch (_) {
      return track.effectiveAudioId;
    }
  }

  void _updateTrackInState(
    String trackId, {
    String? audioVideoId,
    String? mvVideoId,
  }) {
    if (!mounted) return;
    SonaraTrack patch(SonaraTrack t) {
      if (t.id != trackId) return t;
      return t.copyWith(
        videoId: audioVideoId ?? t.videoId,
        audioVideoId: audioVideoId ?? t.audioVideoId,
        mvVideoId: mvVideoId ?? t.mvVideoId,
      );
    }

    state = state.copyWith(
      library: state.library.map(patch).toList(),
      queue: state.queue.map(patch).toList(),
      onlineResults: state.onlineResults.map(patch).toList(),
      currentTrack: state.currentTrack != null
          ? patch(state.currentTrack!)
          : null,
    );
  }

  Future<({String? audioId, String? mvId, String? lrc})?>
      _readBackendStreamCache(SonaraTrack track) async {
    final base = _apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) return null;
    try {
      final res = await _dio.get(
        '$base/api/music/cache',
        queryParameters: {
          'key': _trackKey(track.title, track.artist),
          'title': track.title,
          'artist': track.artist,
        },
      );
      final data = res.data is Map ? res.data as Map : null;
      if (data?['found'] != true || data?['entry'] is! Map) return null;
      final entry = data!['entry'] as Map;
      final audioId = entry['audio_video_id']?.toString() ?? '';
      final mvId = entry['mv_video_id']?.toString() ?? '';
      final lrc = entry['synced_lrc']?.toString() ?? '';
      if (audioId.isNotEmpty || mvId.isNotEmpty) {
        _dualIdMemoryCache[_trackKey(track.title, track.artist)] = (
          audioId: audioId.isNotEmpty ? audioId : null,
          mvId: mvId.isNotEmpty ? mvId : null,
        );
      }
      return (
        audioId: audioId.isNotEmpty ? audioId : null,
        mvId: mvId.isNotEmpty ? mvId : null,
        lrc: lrc.isNotEmpty ? lrc : null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeBackendStreamCache(
    SonaraTrack track, {
    String? audioId,
    String? mvId,
    String? syncedLrc,
  }) async {
    final base = _apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) return;
    try {
      await _dio.post(
        '$base/api/music/cache',
        data: {
          'trackKey': _trackKey(track.title, track.artist),
          'title': track.title,
          'artist': track.artist,
          'album': track.album,
          'durationMs': track.duration.inMilliseconds,
          'artworkUrl': track.artworkUrl ?? '',
          'audioVideoId': audioId ?? track.effectiveAudioId ?? '',
          'mvVideoId': mvId ?? track.mvVideoId ?? '',
          'syncedLrc': syncedLrc ?? '',
        },
      );
    } catch (_) {}
  }

  /// Resolves multiple candidate audio stream URLs for a YouTube video ID:
  /// 1) youtube_explode_dart across multiple clients (androidVr, ios, tv, mweb, default)
  /// 2) Public Piped API fallback (works when mobile IP is throttled by YouTube)
  /// 3) Public Invidious API fallback
  int _maxBitrateForSetting() {
    try {
      final q = _ref?.read(sonaraSettingsProvider).audioQuality ?? 'Jernih';
      switch (q) {
        case 'Hemat':
          return 96;
        case 'Seimbang':
          return 135;
        case 'Jernih':
          return 260;
        default:
          return 9999;
      }
    } catch (_) {
      return 9999;
    }
  }

  Future<File?> _findLocalCachedAudio(SonaraTrack track) async {
    final safe = SonaraVault.sanitizeId(track.id);
    for (final folder in const ['downloads', 'audio_cache']) {
      final dir = await SonaraVault.subDirectory(folder);
      if (dir == null) continue;
      for (final ext in const ['.m4a', '.mp3', '.webm', '.opus']) {
        final f = File('${dir.path}${Platform.pathSeparator}$safe$ext');
        if (await f.exists() && await f.length() > 16 * 1024) {
          return f;
        }
      }
    }
    return null;
  }

  Future<void> _cacheStreamInBackground(
    SonaraTrack track,
    _StreamCandidate cand, {
    bool isDownload = false,
  }) async {
    if (cand.isLocal || cand.isPreview || !cand.url.startsWith('http')) return;
    final folder = isDownload ? 'downloads' : 'audio_cache';
    final dir = await SonaraVault.subDirectory(folder);
    if (dir == null) return;
    final safe = SonaraVault.sanitizeId(track.id);
    final ext = cand.codec.toLowerCase().contains('opus') ? '.webm' : '.m4a';
    final outFile = File('${dir.path}${Platform.pathSeparator}$safe$ext');
    if (await outFile.exists() && await outFile.length() > 32 * 1024) return;
    try {
      await _dio.download(
        cand.url,
        '${outFile.path}.part',
        options: Options(
          headers: cand.httpHeaders,
          receiveTimeout: const Duration(minutes: 2),
        ),
      );
      final part = File('${outFile.path}.part');
      if (await part.exists() && await part.length() > 32 * 1024) {
        await part.rename(outFile.path);
      }
      if (!isDownload) {
        final limitGb = _ref?.read(sonaraSettingsProvider).songCacheLimitGb ?? 1.5;
        await SonaraVault.pruneFolderToLimit(
          'audio_cache',
          (limitGb * 1024 * 1024 * 1024).round(),
        );
      }
    } catch (_) {}
  }

  Future<List<_StreamCandidate>> _resolveYoutubeAudioCandidates(
    String videoId,
  ) async {
    final cached = _ytAudioUrlCache[videoId];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    final maxKbps = _maxBitrateForSetting();
    final out = <_StreamCandidate>[];
    final seen = <String>{};
    void addCand(_StreamCandidate c) {
      if (c.url.startsWith('http') && seen.add(c.url)) {
        out.add(c);
      }
    }

    // Layer 1 & 2: Pair each YouTube client with its exact matching official User-Agent
    final clientSpecs = <({
      yte.YoutubeApiClient client,
      Map<String, String> headers,
    })>[
      (client: yte.YoutubeApiClient.ios, headers: _iosClientHeaders),
      (client: yte.YoutubeApiClient.androidVr, headers: _androidVrHeaders),
      (client: yte.YoutubeApiClient.safari, headers: _safariClientHeaders),
      (client: yte.YoutubeApiClient.tv, headers: _tvClientHeaders),
      (client: yte.YoutubeApiClient.mweb, headers: _streamHttpHeaders),
    ];

    for (final spec in clientSpecs) {
      if (out.length >= 4) break;
      try {
        final manifest = await _yt.videos.streams
            .getManifest(videoId, ytClients: [spec.client])
            .timeout(const Duration(seconds: 6));

        final audioList = manifest.audioOnly.toList()
          ..sort((a, b) => b.bitrate.compareTo(a.bitrate));

        // Prefer M4A/AAC streams matching the user's streamQuality bitrate cap
        final mp4Audio = audioList
            .where((s) => s.container.name.toLowerCase().contains('mp4'))
            .toList();
        final chosenMp4 = mp4Audio.where((s) => s.bitrate.kiloBitsPerSecond <= maxKbps).toList();
        final primaryMp4 = chosenMp4.isNotEmpty ? chosenMp4 : mp4Audio;
        for (final s in primaryMp4.take(2)) {
          addCand(_StreamCandidate(
            url: s.url.toString(),
            httpHeaders: spec.headers,
            bitrateKbps: s.bitrate.kiloBitsPerSecond.round(),
            codec: 'AAC · ${s.bitrate.kiloBitsPerSecond.round()} kbps',
          ));
        }

        if (audioList.isNotEmpty) {
          final best = audioList.first;
          final codecName = best.container.name.toLowerCase().contains('mp4')
              ? 'AAC'
              : 'Opus';
          addCand(_StreamCandidate(
            url: best.url.toString(),
            httpHeaders: spec.headers,
            bitrateKbps: best.bitrate.kiloBitsPerSecond.round(),
            codec: '$codecName · ${best.bitrate.kiloBitsPerSecond.round()} kbps',
          ));
        }

        if (out.isEmpty && manifest.muxed.isNotEmpty) {
          final mx = manifest.muxed.withHighestBitrate();
          addCand(_StreamCandidate(
            url: mx.url.toString(),
            httpHeaders: spec.headers,
            bitrateKbps: mx.bitrate.kiloBitsPerSecond.round(),
            codec: 'MP4 · ${mx.bitrate.kiloBitsPerSecond.round()} kbps',
          ));
        }
      } catch (_) {}
    }

    // Layer 3A: Healthy public Piped mirrors (5s timeout)
    if (out.isEmpty) {
      const pipedHosts = [
        'https://pipedapi.kavin.rocks',
        'https://api.piped.private.coffee',
        'https://pipedapi.adminforge.de',
      ];
      for (final host in pipedHosts) {
        if (out.isNotEmpty) break;
        try {
          final res = await _dio.get(
            '$host/streams/$videoId',
            options: Options(receiveTimeout: const Duration(seconds: 5)),
          );
          final data = res.data is Map ? res.data as Map : null;
          final streams = (data?['audioStreams'] as List?) ?? const [];
          final sorted = streams.whereType<Map>().toList()
            ..sort((a, b) => ((b['bitrate'] as num?) ?? 0)
                .compareTo((a['bitrate'] as num?) ?? 0));
          for (final s in sorted.take(2)) {
            final u = s['url']?.toString() ?? '';
            final br = (((s['bitrate'] as num?) ?? 128000) / 1000).round();
            addCand(_StreamCandidate(
              url: u,
              httpHeaders: _streamHttpHeaders,
              bitrateKbps: br,
              codec: 'Piped · $br kbps',
            ));
          }
        } catch (_) {}
      }
    }

    // Layer 3B: Public Invidious mirrors (5s timeout)
    if (out.isEmpty) {
      const invHosts = [
        'https://inv.nadeko.net',
        'https://yewtu.be',
      ];
      for (final host in invHosts) {
        if (out.isNotEmpty) break;
        try {
          final res = await _dio.get(
            '$host/api/v1/videos/$videoId',
            options: Options(receiveTimeout: const Duration(seconds: 5)),
          );
          final data = res.data is Map ? res.data as Map : null;
          final formats = (data?['adaptiveFormats'] as List?) ?? const [];
          for (final f in formats.whereType<Map>()) {
            final type = (f['type']?.toString() ?? '').toLowerCase();
            if (type.startsWith('audio/')) {
              addCand(_StreamCandidate(
                url: f['url']?.toString() ?? '',
                httpHeaders: _streamHttpHeaders,
                bitrateKbps: 128,
                codec: 'Audio · Stream',
              ));
              if (out.length >= 2) break;
            }
          }
        } catch (_) {}
      }
    }

    if (out.isNotEmpty) {
      _ytAudioUrlCache[videoId] = out;
    }
    return out;
  }

  Future<String?> _resolveYoutubeMvUrl(String videoId) async {
    final cached = _ytMvUrlCache[videoId];
    if (cached != null && cached.isNotEmpty) return cached;
    try {
      final manifest = await _yt.videos.streams.getManifest(
        videoId,
        ytClients: [
          yte.YoutubeApiClient.androidVr,
          yte.YoutubeApiClient.safari,
        ],
      );
      if (manifest.muxed.isNotEmpty) {
        final url = manifest.muxed.withHighestBitrate().url.toString();
        _ytMvUrlCache[videoId] = url;
        return url;
      }
      if (manifest.hls.isNotEmpty) {
        final url = manifest.hls.withHighestBitrate().url.toString();
        _ytMvUrlCache[videoId] = url;
        return url;
      }
    } catch (_) {
      try {
        final manifest = await _yt.videos.streams.getManifest(videoId);
        if (manifest.muxed.isNotEmpty) {
          final url = manifest.muxed.withHighestBitrate().url.toString();
          _ytMvUrlCache[videoId] = url;
          return url;
        }
      } catch (_) {}
    }
    return null;
  }

  /// Public method for pull-to-refresh on Home to reload real catalog tracks.
  Future<void> refreshPopularCatalog() => _loadPopularCatalog();

  Future<void> _loadPopularCatalog() async {
    // v1.3 Zero-Dummy Policy: Never auto-inject songs into the user's Library/Playlists.
    // Users populate their library via Search, YouTube Music/Spotify import, or Local Files.
    return;
  }

  void _initPlayer() {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      _player = null;
      _videoController = null;
      return;
    }
    try {
      _player = Player(
        configuration: const PlayerConfiguration(
          title: 'Sonara',
          bufferSize: 32 * 1024 * 1024,
        ),
      );
      _videoController = VideoController(_player!);
      unawaited(_player!.setVolume(state.volume * 100.0));

      _player!.stream.playing.listen((playing) {
        if (mounted) {
          state = state.copyWith(
            isPlaying: playing,
            isBuffering: playing ? false : state.isBuffering,
          );
        }
      });
      _player!.stream.buffering.listen((buf) {
        if (mounted) {
          state = state.copyWith(isBuffering: buf);
        }
      });
      _player!.stream.position.listen((pos) {
        if (!mounted) return;
        if (state.isPlaying && pos > Duration.zero) {
          _stallWatchdog?.cancel();
          final deltaSec = (pos - _lastTickPosition).inSeconds;
          if (deltaSec > 0 && deltaSec <= 3) {
            _playedSecondsBuffer += deltaSec;
            if (_playedSecondsBuffer >= 60) {
              _playedSecondsBuffer -= 60;
              _recordRealListeningMinute();
            }
          }
          _lastTickPosition = pos;
        }
        state = state.copyWith(position: pos);
      });
      _player!.stream.duration.listen((dur) {
        if (mounted && dur > Duration.zero) {
          state = state.copyWith(duration: dur);
        }
      });
      _player!.stream.error.listen((err) {
        if (!mounted || err.trim().isEmpty) return;
        final lower = err.toLowerCase();
        if (lower.contains('lavfi') || lower.contains('af') || lower.contains('filter')) {
          // Safeguard: clear libmpv audio filter so playback stays audible
          try {
            final dynamic platform = _player?.platform;
            platform?.setProperty('af', '');
          } catch (_) {}
          return;
        }
        unawaited(_tryNextCandidateOnError());
      });
      _player!.stream.completed.listen((done) {
        if (!done || !mounted) return;
        if (state.repeatOne) {
          unawaited(seek(Duration.zero));
          _player?.play();
        } else if (state.autoContinue) {
          unawaited(playNext());
        }
      });
    } catch (_) {
      _player = null;
      _videoController = null;
    }
  }

  void _recordRealListeningMinute() {
    final now = DateTime.now();
    final dayIdx = (now.weekday - 1).clamp(0, 6);
    final hourIdx = now.hour.clamp(0, 23);
    final nextWeekly = List<int>.from(state.weeklyMinutes);
    if (nextWeekly.length == 7) nextWeekly[dayIdx] += 1;
    final nextHourly = List<int>.from(state.hourlyHistogram);
    if (nextHourly.length == 24) nextHourly[hourIdx] += 1;
    state = state.copyWith(
      weeklyMinutes: nextWeekly,
      hourlyHistogram: nextHourly,
    );
    _scheduleVaultSave();
  }

  Future<void> _openCandidate(_StreamCandidate cand, SonaraTrack track) async {
    _stallWatchdog?.cancel();
    _hasLoadedMedia = true;
    final media = cand.isLocal
        ? Media(cand.url)
        : Media(cand.url, httpHeaders: cand.httpHeaders);
    await _player!.open(media);
    await _player!.setVolume(state.volume * 100.0);
    await _player!.setRate(state.bypassOriginal ? 1.0 : state.speedRate);
    await _applyLibmpvFilters();

    if (mounted) {
      state = state.copyWith(
        activeStreamCodec: cand.isLocal ? 'Lokal · Offline' : cand.codec,
        isPlayingPreview: cand.isPreview,
        playbackNotice: cand.isPreview
            ? 'Jaringan membatasi stream penuh. Memutar pratinjau audio, ketuk Coba Ulang untuk memuat penuh.'
            : null,
        clearPlaybackNotice: !cand.isPreview,
      );
    }

    // Background cache if user enabled `cachePlayedSongs`
    if (!cand.isLocal && !cand.isPreview) {
      final shouldCache = _ref?.read(sonaraSettingsProvider).cachePlayedSongs ?? false;
      if (shouldCache) {
        unawaited(_cacheStreamInBackground(track, cand, isDownload: false));
      }
      // 6-second stall watchdog rotates to next client candidate if network rejects stream
      final watchTrackId = track.id;
      final watchIdx = _activeCandidateIdx;
      _stallWatchdog = Timer(const Duration(seconds: 6), () {
        if (!mounted) return;
        if (_activePlaybackTrackId == watchTrackId &&
            _activeCandidateIdx == watchIdx &&
            state.position < const Duration(milliseconds: 500) &&
            state.isPlaying) {
          unawaited(_tryNextCandidateOnError());
        }
      });
    }
  }

  Future<void> _tryNextCandidateOnError() async {
    _stallWatchdog?.cancel();
    if (_player == null || !mounted) return;
    final curTrack = state.currentTrack;
    final nextIdx = _activeCandidateIdx + 1;
    if (curTrack == null ||
        _activePlaybackTrackId != curTrack.id ||
        nextIdx >= _activeCandidates.length) {
      // Drop expired URL cache for this track so next retry fetches fresh URLs
      final vid = curTrack?.effectiveAudioId;
      if (vid != null) _ytAudioUrlCache.remove(vid);
      state = state.copyWith(
        isPlaying: false,
        isBuffering: false,
        playbackError:
            'Seluruh jalur stream ditolak jaringan. Ketuk Coba Jalur Lain untuk mencoba ulang.',
      );
      return;
    }
    _activeCandidateIdx = nextIdx;
    final cand = _activeCandidates[nextIdx];
    try {
      await _openCandidate(cand, curTrack);
    } catch (_) {
      await _tryNextCandidateOnError();
    }
  }

  /// Retries playback from scratch clearing cached stream URLs.
  Future<void> retryCurrentTrack() async {
    final track = state.currentTrack;
    if (track == null) return;
    final vid = track.effectiveAudioId;
    if (vid != null) _ytAudioUrlCache.remove(vid);
    await playTrack(track);
  }

  /// Imports a YouTube Music / YouTube playlist or single video URL into the user's Library.
  Future<SpotifyImportResult?> importYoutubeMusicCollection(String rawUrl) async {
    final url = rawUrl.trim();
    if (url.isEmpty) return null;
    try {
      final listMatch = RegExp(r'[?&]list=([A-Za-z0-9_-]+)').firstMatch(url);
      final tracks = <SonaraTrack>[];
      String title = 'Playlist YouTube Music';
      String kind = 'playlist';

      if (listMatch != null) {
        final plId = listMatch.group(1)!;
        final pl = await _yt.playlists.get(plId);
        title = pl.title.trim().isNotEmpty ? pl.title.trim() : title;
        int idx = 0;
        await for (final v in _yt.playlists.getVideos(plId)) {
          if (idx >= 80) break;
          final norm = normalizeSonaraMetadata(v.title, v.author);
          final dur = v.duration ?? const Duration(minutes: 3, seconds: 20);
          tracks.add(SonaraTrack(
            id: 'yt_${v.id.value}',
            title: norm.title,
            artist: norm.artist,
            album: title,
            sourcePathOrUrl: '',
            duration: dur,
            reffStart: Duration(seconds: (dur.inSeconds * 0.28).round()),
            accentHex: _kSonaraTrackAccents[idx % _kSonaraTrackAccents.length],
            source: TrackSource.youtube,
            videoId: v.id.value,
            audioVideoId: v.id.value,
            artworkUrl: v.thumbnails.highResUrl,
          ));
          idx++;
        }
      } else {
        kind = 'track';
        final v = await _yt.videos.get(url);
        final norm = normalizeSonaraMetadata(v.title, v.author);
        title = norm.title;
        final dur = v.duration ?? const Duration(minutes: 3, seconds: 20);
        tracks.add(SonaraTrack(
          id: 'yt_${v.id.value}',
          title: norm.title,
          artist: norm.artist,
          album: 'YouTube Music',
          sourcePathOrUrl: '',
          duration: dur,
          reffStart: Duration(seconds: (dur.inSeconds * 0.28).round()),
          accentHex: _kSonaraTrackAccents.first,
          source: TrackSource.youtube,
          videoId: v.id.value,
          audioVideoId: v.id.value,
          artworkUrl: v.thumbnails.highResUrl,
        ));
      }

      if (tracks.isEmpty) return null;

      final existingIds = state.library.map((t) => t.id).toSet();
      final mergedLib = [
        ...tracks.where((t) => !existingIds.contains(t.id)),
        ...state.library,
      ];
      final newPl = SonaraPlaylist(
        id: 'yt_pl_${DateTime.now().millisecondsSinceEpoch}',
        name: title,
        accentHex: 0xFFFA2D48,
        trackIds: tracks.map((t) => t.id).toList(),
      );
      final nextUrls = state.syncedYoutubeUrls.contains(url)
          ? state.syncedYoutubeUrls
          : [...state.syncedYoutubeUrls, url];
      state = state.copyWith(
        library: mergedLib,
        playlists: [newPl, ...state.playlists],
        syncedYoutubeUrls: nextUrls,
      );
      _scheduleVaultSave();
      return SpotifyImportResult(
        collectionTitle: title,
        kind: kind,
        tracks: tracks,
      );
    } catch (_) {
      return null;
    }
  }

  /// Imports a local `.lrc` file content for the active track.
  void importLocalLrc(String rawLrc) {
    final parsed = parseSonaraLrc(rawLrc);
    if (parsed.isEmpty) return;
    state = state.copyWith(
      lyrics: parsed,
      loadingLyrics: false,
      lyricsSource: 'LRC Lokal',
    );
  }

  Future<void> addLocalTrack(String path, String fileName) async {
    final baseName = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');
    final norm = normalizeSonaraMetadata(baseName, 'File Lokal');
    final track = SonaraTrack(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      title: norm.title,
      artist: norm.artist,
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
    final pl = SonaraPlaylist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: clean,
      accentHex: _kSonaraTrackAccents[
          state.playlists.length % _kSonaraTrackAccents.length],
      trackIds:
          state.currentTrack != null ? [state.currentTrack!.id] : const [],
    );
    state = state.copyWith(playlists: [...state.playlists, pl]);
    _scheduleVaultSave();
  }

  void toggleFavorite(String trackId) {
    final next = Set<String>.from(state.favoriteIds);
    if (next.contains(trackId)) {
      next.remove(trackId);
    } else {
      next.add(trackId);
    }
    state = state.copyWith(favoriteIds: next);
    _scheduleVaultSave();
    if (next.contains(trackId)) {
      final autoDl = _ref?.read(sonaraSettingsProvider).autoDownloadLiked ?? false;
      if (autoDl && state.currentTrack?.id == trackId && _activeCandidates.isNotEmpty) {
        unawaited(_cacheStreamInBackground(
          state.currentTrack!,
          _activeCandidates[_activeCandidateIdx],
          isDownload: true,
        ));
      }
    }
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

  /// Switches smoothly between Studio Audio (`Lagu`) and Official Music Video (`MV`)
  /// right inside the player stage.
  Future<void> setVideoMode(bool enableMv) async {
    if (state.videoMode == enableMv) return;
    final track = state.currentTrack;
    final savedPos = state.position;
    final savedStudioDur = track?.duration ?? state.duration;

    state = state.copyWith(
      videoMode: enableMv,
      loadingMv: enableMv,
    );

    if (track == null || track.isLocalFile) {
      state = state.copyWith(loadingMv: false);
      return;
    }

    if (_player == null) {
      state = state.copyWith(loadingMv: false);
      return;
    }

    try {
      if (enableMv) {
        final mvVid = await _resolveOfficialMvVideoId(track);
        if (!mounted || !state.videoMode || state.currentTrack?.id != track.id) {
          return;
        }
        final mvUrl =
            mvVid != null ? await _resolveYoutubeMvUrl(mvVid) : null;
        if (mvUrl != null && mvUrl.isNotEmpty) {
          _hasLoadedMedia = true;
          await _player!.open(Media(mvUrl));
          await _player!.setVolume(state.volume * 100.0);
          // Carry playback position across if MV duration is close to studio track
          await Future<void>.delayed(const Duration(milliseconds: 220));
          final newDur = _player!.state.duration;
          if (newDur > Duration.zero &&
              (newDur.inSeconds - savedStudioDur.inSeconds).abs() <= 10) {
            await _player!.seek(savedPos);
          } else if (mvVid != null) {
            // MV has an intro/outro scene: prefer MV closed captions if available
            unawaited(_tryOverlayMvCaptions(mvVid));
          }
        }
      } else {
        final audioVid = await _resolveBestAudioVideoId(track);
        if (!mounted || state.videoMode || state.currentTrack?.id != track.id) {
          return;
        }
        final audioCand = audioVid != null
            ? (await _resolveYoutubeAudioCandidates(audioVid)).firstOrNull
            : null;
        if (audioCand != null) {
          _hasLoadedMedia = true;
          await _player!.open(
            Media(audioCand.url, httpHeaders: audioCand.httpHeaders),
          );
          await _player!.setVolume(state.volume * 100.0);
          await _applyLibmpvFilters();
          if (savedPos < savedStudioDur) {
            await _player!.seek(savedPos);
          }
          unawaited(fetchLyricsForTrack(track));
        }
      }
    } catch (_) {}

    if (mounted) {
      state = state.copyWith(loadingMv: false);
    }
  }

  void setLyricsOffsetMs(int offsetMs) {
    state = state.copyWith(lyricsOffsetMs: offsetMs.clamp(-15000, 15000));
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
    _stallWatchdog?.cancel();
    _lastTickPosition = Duration.zero;
    final sessionId = ++_playbackSessionId;

    final inLib = state.library.any((t) => t.id == track.id);
    final updatedLib = inLib
        ? state.library
            .map((t) =>
                t.id == track.id ? t.copyWith(playCount: t.playCount + 1) : t)
            .toList()
        : [track.copyWith(playCount: track.playCount + 1), ...state.library];

    final inQueue = state.queue.any((t) => t.id == track.id);
    final nextQueue = inQueue ? state.queue : [track, ...state.queue];

    state = state.copyWith(
      library: updatedLib,
      queue: nextQueue,
      currentTrack: track.copyWith(playCount: track.playCount + 1),
      position: Duration.zero,
      duration: track.duration,
      isPlaying: true,
      isBuffering: _player != null,
      isPlayingPreview: false,
      clearPlaybackError: true,
      clearPlaybackNotice: true,
      loadingMv: state.videoMode && !track.isLocalFile,
    );
    _scheduleVaultSave();

    // Create a single shared Future for audioVideoId so Lyrics never races ahead!
    Future<String?>? audioVidFuture;
    if (!track.isLocalFile &&
        track.source != TrackSource.audius &&
        track.source != TrackSource.r2) {
      audioVidFuture = _resolveBestAudioVideoId(track);
    }

    unawaited(fetchLyricsForTrack(track, audioVideoIdFuture: audioVidFuture));

    if (!track.isLocalFile) {
      unawaited(_resolveOfficialMvVideoId(track));
    }

    if (_player == null) {
      state = state.copyWith(loadingMv: false, isBuffering: false);
      _startSimulatedTicker();
      return;
    }

    final candidates = <_StreamCandidate>[];

    // Layer 0: Local file or cached/downloaded audio on disk (0 ms network)
    if (track.isLocalFile) {
      if (track.sourcePathOrUrl.isNotEmpty) {
        candidates.add(_StreamCandidate(
          url: track.sourcePathOrUrl,
          codec: 'Lokal',
          isLocal: true,
        ));
      }
    } else if (state.videoMode) {
      final mvVid = await _resolveOfficialMvVideoId(track);
      if (mvVid != null && mvVid.isNotEmpty) {
        final mvUrl = await _resolveYoutubeMvUrl(mvVid);
        if (mvUrl != null && mvUrl.isNotEmpty) {
          candidates.add(_StreamCandidate(
            url: mvUrl,
            httpHeaders: _androidVrHeaders,
            codec: 'MV · Video',
          ));
        }
      }
    } else {
      final cachedFile = await _findLocalCachedAudio(track);
      if (cachedFile != null) {
        candidates.add(_StreamCandidate(
          url: cachedFile.path,
          codec: 'Offline · Cache',
          isLocal: true,
        ));
      }

      if (track.source == TrackSource.audius || track.source == TrackSource.r2) {
        if (track.sourcePathOrUrl.isNotEmpty) {
          candidates.add(_StreamCandidate(
            url: track.sourcePathOrUrl,
            httpHeaders: _streamHttpHeaders,
            codec: track.source == TrackSource.audius ? 'Audius · 320 kbps' : 'Cloud R2',
          ));
        }
      } else {
        final audioVid = audioVidFuture != null ? await audioVidFuture : null;
        if (audioVid != null && audioVid.isNotEmpty) {
          candidates.addAll(await _resolveYoutubeAudioCandidates(audioVid));
        }
        // Layer 5: Instant official AAC preview fallback with honest UI banner
        if (track.previewUrl != null && track.previewUrl!.startsWith('http')) {
          candidates.add(_StreamCandidate(
            url: track.previewUrl!,
            httpHeaders: _streamHttpHeaders,
            bitrateKbps: 256,
            codec: 'Pratinjau AAC · 256 kbps',
            isPreview: true,
          ));
        }
      }
    }

    if (!mounted || sessionId != _playbackSessionId) return;
    state = state.copyWith(loadingMv: false);

    if (candidates.isEmpty) {
      state = state.copyWith(
        isPlaying: false,
        isBuffering: false,
        playbackError:
            'Sumber audio belum ditemukan atau ditolak jaringan. Ketuk Coba Jalur Lain.',
      );
      return;
    }

    _activePlaybackTrackId = track.id;
    _activeCandidates = candidates;
    _activeCandidateIdx = 0;

    try {
      await _openCandidate(candidates.first, track);
    } catch (_) {
      await _tryNextCandidateOnError();
    }
  }

  void _startSimulatedTicker() {
    _simTimer?.cancel();
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) return;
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

  /// Clears play count history & recent searches locally.
  void clearPlayHistory() {
    final resetLibrary = state.library
        .map((t) => t.copyWith(playCount: 0))
        .toList();
    final resetCurrent = state.currentTrack?.copyWith(playCount: 0);
    state = state.copyWith(
      library: resetLibrary,
      currentTrack: resetCurrent,
      recentSearches: const [],
    );
  }

  /// Multi-source search:
  /// - Spotify link (`open.spotify.com/track|album|playlist/...`) -> imports clean collection
  /// - `'Semua'` / `'Spotify'` -> Clean Spotify/iTunes HD metadata (streams via YT Music Topic + Official MV)
  /// - `'YouTube'` -> Direct YouTube Music / MV search
  /// - `'Audius'` -> Legal full-length Audius indie stream catalog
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
      ...state.recentSearches
          .where((s) => s.toLowerCase() != clean.toLowerCase()),
    ].take(8).toList();

    state = state.copyWith(
      searchingOnline: true,
      activeSearchSource: sourceFilter,
      recentSearches: nextRecent,
    );

    if (clean.contains('open.spotify.com/')) {
      final imported =
          await importSpotifyCollection(clean, apiBaseUrl: apiBaseUrl);
      if (imported != null) return;
    }

    List<SonaraTrack> found = const [];
    if (sourceFilter == 'Audius') {
      found = await _searchAudiusTracks(clean, limit: 15);
      if (found.isEmpty) {
        found = await _searchYoutubeTracks(clean, limit: 12);
      }
    } else if (sourceFilter == 'YouTube') {
      found = await _searchYoutubeTracks(clean, limit: 15);
    } else {
      found = await _searchCleanCatalog(
        clean,
        apiBaseUrl: apiBaseUrl,
        limit: 15,
      );
    }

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
    16000,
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
            'equalizer=f=${_eqFreqs[i]}:t=q:w=1.4:g=${g.toStringAsFixed(1)}',
          );
        }
      }
      if (state.roomReverb > 0.05) {
        final decay =
            (state.roomReverb * 0.55).clamp(0.05, 0.6).toStringAsFixed(2);
        parts.add('aecho=0.8:0.88:55:$decay');
      }
      final filter = parts.isEmpty ? '' : 'lavfi=[${parts.join(",")}]';
      try {
        await platform.setProperty('af', filter);
      } catch (_) {
        await platform.setProperty('af', '');
      }
      // Audio precision & USB DAC hints
      try {
        final s = _ref?.read(sonaraSettingsProvider);
        if (s != null) {
          final fmt = switch (s.audioPrecision) {
            '16-bit' => 's16',
            '32-bit' => 'float',
            _ => 's32',
          };
          await platform.setProperty('audio-format', fmt);
          if (s.prioritizeUsbDac) {
            await platform.setProperty('audio-exclusive', 'yes');
          }
        }
      } catch (_) {}
    } catch (_) {}
  }

  // ===========================================================================
  // 3. 3-TIER SYNCED LYRICS (Cache -> LRCLIB Duration+ms -> YouTube CC + ID Sub)
  // ===========================================================================

  String _cleanSongQuery(String raw) {
    return raw
        .replaceAll(RegExp(r'\s*[\(\[].*?[\)\]]'), '')
        .replaceAll(
          RegExp(
            r'\s*-\s*(Remaster.*|Live.*|Radio.*|Acoustic.*|From\s+.*)',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
  }

  List<LyricLine> _parsePlainLyrics(String plain, Duration totalDur) {
    final lines = plain
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (lines.isEmpty) return const [];
    final stepMs =
        (totalDur.inMilliseconds / max(1, lines.length + 1)).round().clamp(
              2200,
              5500,
            );
    return List.generate(
      lines.length,
      (i) => LyricLine(
        timestamp: Duration(milliseconds: i * stepMs),
        text: lines[i],
      ),
    );
  }

  Future<void> fetchLrclibLyrics(String title, String artist) async {
    final dummy = SonaraTrack(
      id: 'tmp',
      title: title,
      artist: artist,
      album: '',
      sourcePathOrUrl: '',
      duration: state.duration,
      reffStart: const Duration(seconds: 50),
      accentHex: 0xFFFF7A1A,
    );
    await fetchLyricsForTrack(dummy);
  }

  Future<void> fetchLyricsForTrack(
    SonaraTrack track, {
    Future<String?>? audioVideoIdFuture,
  }) async {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    state = state.copyWith(loadingLyrics: true);
    final cleanTitle = _cleanSongQuery(track.title);
    final cleanArtist =
        _cleanSongQuery(track.artist.split(',').first.trim());
    final targetSec = track.duration.inSeconds;

    // Tier 0: Check backend Neon DB cache first
    final cached = await _readBackendStreamCache(track);
    if (cached?.lrc != null && cached!.lrc!.isNotEmpty) {
      final parsed = parseSonaraLrc(cached.lrc!);
      if (parsed.isNotEmpty && mounted) {
        state = state.copyWith(
          lyrics: parsed,
          loadingLyrics: false,
          lyricsSource: 'LRCLIB',
        );
        return;
      }
    }

    // Tier 1A: Exact LRCLIB lookup WITH duration parameter for studio sync
    try {
      final params = <String, dynamic>{
        'track_name': cleanTitle,
        'artist_name': cleanArtist,
      };
      if (targetSec > 30) {
        params['duration'] = targetSec;
      }
      if (track.album.isNotEmpty &&
          track.album != 'Single' &&
          track.album != 'YouTube' &&
          track.album != 'YT Music') {
        params['album_name'] = _cleanSongQuery(track.album);
      }

      final res = await _dio.get(
        'https://lrclib.net/api/get',
        queryParameters: params,
      );
      if (res.data is Map) {
        final m = res.data as Map<String, dynamic>;
        final synced = m['syncedLyrics'] as String?;
        if (synced != null && synced.isNotEmpty) {
          final parsed = parseSonaraLrc(synced);
          if (parsed.isNotEmpty && mounted) {
            state = state.copyWith(
              lyrics: parsed,
              loadingLyrics: false,
              lyricsSource: 'LRCLIB',
            );
            unawaited(_writeBackendStreamCache(track, syncedLrc: synced));
            return;
          }
        }
      }
    } catch (_) {}

    // Tier 1B: Fuzzy LRCLIB search scored by closest duration match
    List<LyricLine>? plainFallback;
    try {
      final res = await _dio.get(
        'https://lrclib.net/api/search',
        queryParameters: {'q': '$cleanTitle $cleanArtist'.trim()},
      );
      if (res.data is List && (res.data as List).isNotEmpty) {
        final list = (res.data as List).whereType<Map>().toList();
        String? bestSyncedRaw;
        int bestDiff = 999999;

        for (final entry in list) {
          final synced = entry['syncedLyrics'] as String?;
          if (synced == null || synced.isEmpty) continue;
          final entryDur = (entry['duration'] as num?)?.round() ?? targetSec;
          final diff = targetSec > 0 ? (entryDur - targetSec).abs() : 0;
          if (diff < bestDiff) {
            bestDiff = diff;
            bestSyncedRaw = synced;
          }
        }

        if (bestSyncedRaw != null) {
          final parsed = parseSonaraLrc(bestSyncedRaw);
          if (parsed.isNotEmpty && mounted) {
            state = state.copyWith(
              lyrics: parsed,
              loadingLyrics: false,
              lyricsSource: 'LRCLIB',
            );
            unawaited(
              _writeBackendStreamCache(track, syncedLrc: bestSyncedRaw),
            );
            return;
          }
        }

        final plain = list.first['plainLyrics'] as String?;
        if (plain != null && plain.isNotEmpty) {
          plainFallback = _parsePlainLyrics(plain, track.duration);
        }
      }
    } catch (_) {}

    // Tier 2: Await resolved audioVideoIdFuture (zero race condition!) for YouTube Closed Captions + translation
    String? resolvedAudioId = track.effectiveAudioId;
    if ((resolvedAudioId == null || resolvedAudioId.isEmpty) &&
        audioVideoIdFuture != null) {
      try {
        resolvedAudioId = await audioVideoIdFuture;
      } catch (_) {}
    }
    final vid = state.videoMode
        ? (track.mvVideoId ?? resolvedAudioId)
        : (resolvedAudioId ?? track.mvVideoId);
    if (vid != null && vid.isNotEmpty) {
      final ccLines = await _fetchYoutubeClosedCaptions(vid);
      if (ccLines.isNotEmpty && mounted) {
        state = state.copyWith(
          lyrics: ccLines,
          loadingLyrics: false,
          lyricsSource: 'YouTube CC',
        );
        return;
      }
    }

    if (plainFallback != null && plainFallback.isNotEmpty && mounted) {
      state = state.copyWith(
        lyrics: plainFallback,
        loadingLyrics: false,
        lyricsSource: 'LRCLIB',
      );
      return;
    }

    // Zero fake/placeholder lyrics: leave empty so UI shows honest empty state + Retry / Import .LRC
    if (mounted) {
      state = state.copyWith(
        lyrics: const [],
        loadingLyrics: false,
        lyricsSource: '',
      );
    }
  }

  /// Overlays MV-specific closed captions when watching an Official MV whose
  /// theatrical intro shifts studio audio timestamps.
  Future<void> _tryOverlayMvCaptions(String mvVideoId) async {
    final cc = await _fetchYoutubeClosedCaptions(mvVideoId);
    if (cc.length >= 4 && mounted && state.videoMode) {
      state = state.copyWith(
        lyrics: cc,
        lyricsSource: 'YouTube CC',
        loadingLyrics: false,
      );
    }
  }

  Future<List<LyricLine>> _fetchYoutubeClosedCaptions(String videoId) async {
    try {
      final manifest = await _yt.videos.closedCaptions.getManifest(videoId);
      final nonAuto =
          manifest.tracks.where((t) => !t.isAutoGenerated).toList();
      final pool = nonAuto.isNotEmpty ? nonAuto : manifest.tracks;
      if (pool.isEmpty) return const [];

      // Prefer primary lyric track + optional Indonesian translation track
      yte.ClosedCaptionTrackInfo primaryInfo = pool.first;
      yte.ClosedCaptionTrackInfo? indoInfo;

      for (final info in pool) {
        final code = info.language.code.toLowerCase();
        if (code.startsWith('id')) {
          indoInfo ??= info;
        } else if (code.startsWith('en') ||
            code.startsWith('ko') ||
            code.startsWith('ja')) {
          primaryInfo = info;
        }
      }
      if (indoInfo != null && primaryInfo.language.code == indoInfo.language.code) {
        indoInfo = null;
      }

      final primaryTrack = await _yt.videos.closedCaptions.get(primaryInfo);
      Map<int, String>? indoBySec;
      if (indoInfo != null) {
        try {
          final trTrack = await _yt.videos.closedCaptions.get(indoInfo);
          indoBySec = {
            for (final c in trTrack.captions)
              c.offset.inSeconds:
                  c.text.replaceAll('\n', ' ').replaceAll('♪', '').trim(),
          };
        } catch (_) {}
      }

      final out = <LyricLine>[];
      for (final cap in primaryTrack.captions) {
        final clean = cap.text
            .replaceAll('\n', ' ')
            .replaceAll(RegExp(r'^[♪♫\s]+|[♪♫\s]+$'), '')
            .trim();
        if (clean.isEmpty) continue;
        String? tr;
        if (indoBySec != null) {
          tr = indoBySec[cap.offset.inSeconds] ??
              indoBySec[cap.offset.inSeconds - 1] ??
              indoBySec[cap.offset.inSeconds + 1];
          if (tr != null && (tr.isEmpty || tr == clean)) tr = null;
        }
        out.add(LyricLine(
          timestamp: cap.offset,
          text: clean,
          translation: tr,
        ));
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    _sleepTimer?.cancel();
    _stallWatchdog?.cancel();
    _persistDebounce?.cancel();
    _player?.dispose();
    _yt.close();
    super.dispose();
  }
}

final audioEngineProvider =
    StateNotifierProvider<AudioEngineNotifier, AudioState>(
  (ref) => AudioEngineNotifier(ref),
);
