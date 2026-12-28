import 'dart:async';
import 'dart:convert';
import 'dart:io'
    show
        HttpServer,
        InternetAddress,
        InternetAddressType,
        NetworkInterface,
        WebSocket,
        WebSocketTransformer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_tokens.dart';

class ListenRoom {
  final String id;
  final String code;
  final String title;
  final String hostName;
  final String trackTitle;
  final String trackArtist;
  final int listeners;
  final int accentHex;
  final String wsAddress;

  const ListenRoom({
    required this.id,
    required this.code,
    required this.title,
    required this.hostName,
    required this.trackTitle,
    required this.trackArtist,
    required this.listeners,
    required this.accentHex,
    this.wsAddress = '',
  });
}

class RoomChatMessage {
  final String id;
  final String sender;
  final String text;
  final String timeLabel;

  const RoomChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timeLabel,
  });
}

class ListenTogetherScreen extends ConsumerStatefulWidget {
  const ListenTogetherScreen({super.key});

  @override
  ConsumerState<ListenTogetherScreen> createState() =>
      _ListenTogetherScreenState();
}

class _ListenTogetherScreenState extends ConsumerState<ListenTogetherScreen> {
  final TextEditingController _codeCtrl = TextEditingController();
  final TextEditingController _chatCtrl = TextEditingController();
  final Dio _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 5)));

  List<ListenRoom> _rooms = const [];
  List<RoomChatMessage> _messages = const [];
  String? _joinedRoomId;
  bool _loadingRemote = false;
  int _skipVotes = 0;

  HttpServer? _lanServer;
  final List<WebSocket> _hostPeers = [];
  WebSocket? _clientSocket;
  String? _lanStatusBanner;

  @override
  void initState() {
    super.initState();
    unawaited(_syncRemoteRooms());
  }

  @override
  void dispose() {
    _closeNetworkSession();
    _codeCtrl.dispose();
    _chatCtrl.dispose();
    super.dispose();
  }

  void _closeNetworkSession() {
    for (final s in _hostPeers) {
      try {
        s.close();
      } catch (_) {}
    }
    _hostPeers.clear();
    try {
      _clientSocket?.close();
    } catch (_) {}
    _clientSocket = null;
    try {
      _lanServer?.close(force: true);
    } catch (_) {}
    _lanServer = null;
  }

  String _nowLabel() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}';
  }

  Future<String> _findLocalLanIp() async {
    if (kIsWeb) return '127.0.0.1';
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback && addr.address.contains('.')) {
            return addr.address;
          }
        }
      }
    } catch (_) {}
    return '127.0.0.1';
  }

  Future<void> _syncRemoteRooms() async {
    final api = ref.read(sonaraSettingsProvider).apiBaseUrl.trim();
    if (api.isEmpty) return;
    setState(() => _loadingRemote = true);
    try {
      final base = api.replaceAll(RegExp(r'/+$'), '');
      final res = await _dio.get('$base/api/rooms');
      final list = (res.data is List ? res.data as List : const []);
      final remote = list.whereType<Map>().map((m) {
        return ListenRoom(
          id: '${m['id'] ?? 'rm_${DateTime.now().millisecondsSinceEpoch}'}',
          code: '${m['code'] ?? 'ROOM'}',
          title: '${m['title'] ?? 'Ruang Sonara'}',
          hostName: '${m['host_name'] ?? 'Host'}',
          trackTitle: '${m['track_title'] ?? 'Belum ada lagu'}',
          trackArtist: '${m['track_artist'] ?? ''}',
          listeners: (m['listeners'] as num?)?.toInt() ?? 1,
          accentHex: 0xFFFA2D48,
        );
      }).toList();
      if (mounted) {
        setState(() {
          _rooms = remote;
          _loadingRemote = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingRemote = false);
    }
  }

  void _broadcastHostEvent(Map<String, dynamic> payload) {
    final raw = jsonEncode(payload);
    for (final peer in List<WebSocket>.from(_hostPeers)) {
      try {
        peer.add(raw);
      } catch (_) {
        _hostPeers.remove(peer);
      }
    }
  }

  Future<void> _openCreateRoomDialog() async {
    final titleCtrl = TextEditingController();
    final created = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buka ruang baru'),
        content: TextField(
          controller: titleCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nama ruang',
            hintText: 'Contoh: Belajar Malam Bareng',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, titleCtrl.text.trim()),
            child: const Text('Buka'),
          ),
        ],
      ),
    );
    titleCtrl.dispose();
    if (created == null || created.isEmpty || !mounted) return;

    await _startHostRoom(created);
  }

  Future<void> _startHostRoom(String roomTitle) async {
    _closeNetworkSession();
    final auth = ref.read(authProvider);
    final audio = ref.read(audioEngineProvider);
    final hostName = auth.session.displayName;
    String wsAddr = '';
    String code = 'SNR${DateTime.now().millisecondsSinceEpoch % 10000}';

    if (!kIsWeb) {
      try {
        final server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
        _lanServer = server;
        final ip = await _findLocalLanIp();
        wsAddr = 'ws://$ip:${server.port}';
        final encoded = base64Url
            .encode(utf8.encode('$ip:${server.port}'))
            .replaceAll('=', '');
        code = 'sonara://jam/$encoded';

        server.listen((req) async {
          if (WebSocketTransformer.isUpgradeRequest(req)) {
            final ws = await WebSocketTransformer.upgrade(req);
            _hostPeers.add(ws);
            final cur = ref.read(audioEngineProvider);
            ws.add(jsonEncode({
              'type': 'sync',
              'title': cur.currentTrack?.title ?? '',
              'artist': cur.currentTrack?.artist ?? '',
              'playing': cur.isPlaying,
              'positionMs': cur.position.inMilliseconds,
            }));
            if (mounted) {
              setState(() {
                _rooms = _rooms.map((r) {
                  if (r.id == _joinedRoomId) {
                    return ListenRoom(
                      id: r.id,
                      code: r.code,
                      title: r.title,
                      hostName: r.hostName,
                      trackTitle: r.trackTitle,
                      trackArtist: r.trackArtist,
                      listeners: 1 + _hostPeers.length,
                      accentHex: r.accentHex,
                      wsAddress: r.wsAddress,
                    );
                  }
                  return r;
                }).toList();
              });
            }
            ws.listen(
              (data) => _handleIncomingPeerMessage(data),
              onDone: () => _hostPeers.remove(ws),
              onError: (_) => _hostPeers.remove(ws),
            );
          } else {
            req.response
              ..statusCode = 200
              ..write('Sonara Listen Together LAN Node')
              ..close();
          }
        });
        _lanStatusBanner = 'Server LAN aktif di $ip:${server.port}';
      } catch (_) {
        _lanStatusBanner = 'Ruang lokal aktif (jaringan LAN tidak tersedia).';
      }
    }

    final room = ListenRoom(
      id: 'lan_${DateTime.now().millisecondsSinceEpoch}',
      code: code,
      title: roomTitle,
      hostName: hostName,
      trackTitle: audio.currentTrack?.title ?? 'Belum memutar lagu',
      trackArtist: audio.currentTrack?.artist ?? 'Pilih lagu di Sonara',
      listeners: 1,
      accentHex: 0xFFFA2D48,
      wsAddress: wsAddr,
    );

    if (mounted) {
      setState(() {
        _rooms = [room, ..._rooms];
        _joinedRoomId = room.id;
        _messages = const [];
        _skipVotes = 0;
      });
    }
  }

  Future<void> _joinByCode(String rawInput) async {
    final input = rawInput.trim();
    if (input.isEmpty) return;

    for (final r in _rooms) {
      if (r.code.toLowerCase() == input.toLowerCase()) {
        setState(() => _joinedRoomId = r.id);
        return;
      }
    }

    String? targetWs;
    if (input.startsWith('ws://')) {
      targetWs = input;
    } else if (input.startsWith('sonara://jam/')) {
      try {
        var b64 = input.substring('sonara://jam/'.length).trim();
        while (b64.length % 4 != 0) {
          b64 += '=';
        }
        final hostPort = utf8.decode(base64Url.decode(b64));
        targetWs = 'ws://$hostPort';
      } catch (_) {}
    }

    if (targetWs != null && !kIsWeb) {
      try {
        _closeNetworkSession();
        final ws =
            await WebSocket.connect(targetWs).timeout(const Duration(seconds: 5));
        _clientSocket = ws;
        ws.listen(
          (data) => _handleIncomingPeerMessage(data),
          onDone: () {
            if (mounted) {
              setState(() => _lanStatusBanner = 'Koneksi ke host terputus.');
            }
          },
        );
        final room = ListenRoom(
          id: 'peer_${DateTime.now().millisecondsSinceEpoch}',
          code: input,
          title: 'Ruang Wi-Fi Bersama',
          hostName: 'Host LAN',
          trackTitle: 'Menyinkronkan...',
          trackArtist: targetWs,
          listeners: 2,
          accentHex: 0xFF169E74,
          wsAddress: targetWs,
        );
        if (mounted) {
          setState(() {
            _rooms = [room, ..._rooms];
            _joinedRoomId = room.id;
            _lanStatusBanner = 'Tersambung ke $targetWs';
          });
        }
        return;
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal menyambung ke host. Pastikan satu Wi-Fi/hotspot.'),
            ),
          );
        }
        return;
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kode ruang tidak ditemukan. Tempel kode sonara://jam/... yang valid.'),
        ),
      );
    }
  }

  void _handleIncomingPeerMessage(dynamic raw) {
    if (!mounted) return;
    try {
      final m = jsonDecode(raw.toString()) as Map<String, dynamic>;
      final type = m['type'] as String? ?? '';
      if (type == 'chat') {
        final msg = RoomChatMessage(
          id: 'm_${DateTime.now().millisecondsSinceEpoch}',
          sender: m['sender'] as String? ?? 'Tamu',
          text: m['text'] as String? ?? '',
          timeLabel: _nowLabel(),
        );
        setState(() => _messages = [..._messages, msg]);
        if (_lanServer != null) _broadcastHostEvent(m);
      } else if (type == 'vote_skip') {
        setState(() => _skipVotes += 1);
        if (_skipVotes >= 3) {
          _skipVotes = 0;
          unawaited(ref.read(audioEngineProvider.notifier).playNext());
        }
      }
    } catch (_) {}
  }

  void _sendChat() {
    final txt = _chatCtrl.text.trim();
    if (txt.isEmpty) return;
    _chatCtrl.clear();
    final sender = ref.read(authProvider).session.displayName;
    final msg = RoomChatMessage(
      id: 'm_${DateTime.now().millisecondsSinceEpoch}',
      sender: sender,
      text: txt,
      timeLabel: _nowLabel(),
    );
    setState(() => _messages = [..._messages, msg]);
    final payload = {'type': 'chat', 'sender': sender, 'text': txt};
    if (_lanServer != null) {
      _broadcastHostEvent(payload);
    } else if (_clientSocket != null) {
      _clientSocket!.add(jsonEncode(payload));
    }
  }

  void _voteSkip() {
    setState(() => _skipVotes += 1);
    final payload = {'type': 'vote_skip'};
    if (_lanServer != null) _broadcastHostEvent(payload);
    if (_clientSocket != null) _clientSocket!.add(jsonEncode(payload));
    if (_skipVotes >= 3) {
      _skipVotes = 0;
      unawaited(ref.read(audioEngineProvider.notifier).playNext());
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final joined = _rooms.where((r) => r.id == _joinedRoomId).firstOrNull;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dengar Bersama',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Sinkronkan pemutaran langsung lewat Wi-Fi lokal atau server Sonara',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: _openCreateRoomDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Buka ruang'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _codeCtrl,
                    decoration: InputDecoration(
                      hintText: 'Tempel kode ruang (sonara://jam/...)',
                      prefixIcon: const Icon(Icons.qr_code_scanner_rounded),
                      filled: true,
                      fillColor: alphaColor(scheme.surface, 0.8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            BorderSide(color: Theme.of(context).dividerColor),
                      ),
                    ),
                    onSubmitted: _joinByCode,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: () => _joinByCode(_codeCtrl.text),
                  child: const Text('Gabung'),
                ),
              ],
            ),
            if (_lanStatusBanner != null) ...[
              const SizedBox(height: 10),
              Text(
                _lanStatusBanner!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
            const SizedBox(height: 18),
            if (joined != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: alphaColor(scheme.surface, 0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: alphaColor(scheme.primary, 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                joined.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '${joined.hostName} · ${joined.listeners} pendengar',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            _closeNetworkSession();
                            setState(() {
                              _joinedRoomId = null;
                              _lanStatusBanner = null;
                            });
                          },
                          child: const Text('Keluar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: QrImageView(
                            data: joined.code,
                            size: 88,
                            backgroundColor: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kode ruang aktif',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                joined.code,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: joined.code),
                                      );
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Kode ruang disalin.'),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.copy_rounded, size: 15),
                                    label: const Text('Salin'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _voteSkip,
                                    icon: const Icon(Icons.skip_next_rounded,
                                        size: 15),
                                    label: Text('Lewati ($_skipVotes/3)'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Text(
                      'Obrolan ruang',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    if (_messages.isEmpty)
                      Text(
                        'Belum ada pesan. Kirim pesan pertama ke teman di ruang ini.',
                        style: Theme.of(context).textTheme.bodySmall,
                      )
                    else
                      ..._messages.map(
                        (m) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${m.sender}: ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  m.text,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              Text(
                                m.timeLabel,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _chatCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Tulis pesan...',
                              isDense: true,
                            ),
                            onSubmitted: (_) => _sendChat(),
                          ),
                        ),
                        IconButton(
                          onPressed: _sendChat,
                          icon: const Icon(Icons.send_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (_loadingRemote)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_rooms.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: alphaColor(scheme.surface, 0.72),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.groups_rounded,
                      size: 40,
                      color: alphaColor(scheme.onSurface, 0.45),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Belum ada ruang aktif',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Buka ruang baru untuk mulai mendengarkan musik bareng teman di Wi-Fi yang sama, atau tempel kode ruang dari temanmu.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _openCreateRoomDialog,
                      icon: const Icon(Icons.sensors_rounded, size: 18),
                      label: const Text('Buka Ruang Pertama'),
                    ),
                  ],
                ),
              )
            else
              ..._rooms.map(
                (r) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Color(r.accentHex),
                      child: const Icon(Icons.music_note_rounded,
                          color: Colors.white),
                    ),
                    title: Text(r.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${r.hostName} · ${r.trackTitle}'),
                    trailing: FilledButton.tonal(
                      onPressed: () => setState(() => _joinedRoomId = r.id),
                      child: Text(r.id == _joinedRoomId ? 'Aktif' : 'Masuk'),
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
