import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  const ListenRoom({
    required this.id,
    required this.code,
    required this.title,
    required this.hostName,
    required this.trackTitle,
    required this.trackArtist,
    required this.listeners,
    required this.accentHex,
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

  String? _joinedRoomId;
  bool _loadingRemote = false;

  List<ListenRoom> _rooms = const [
    ListenRoom(
      id: 'rm_1',
      code: 'FOKUS1',
      title: 'Belajar Malam Bareng',
      hostName: 'Raka',
      trackTitle: 'Fokus Tengah Malam',
      trackArtist: 'Sonara Lo-Fi Collective',
      listeners: 18,
      accentHex: 0xFFFF7A1A,
    ),
    ListenRoom(
      id: 'rm_2',
      code: 'HUJAN2',
      title: 'Hujan & Kopi Sore',
      hostName: 'Nadia',
      trackTitle: 'Hujan di Perpustakaan',
      trackArtist: 'Calm Tide Studio',
      listeners: 12,
      accentHex: 0xFF169E74,
    ),
    ListenRoom(
      id: 'rm_3',
      code: 'SKRIP3',
      title: 'Kebut Skripsi 02.00',
      hostName: 'Dimas',
      trackTitle: 'Ruang Tenang 02.00',
      trackArtist: 'Kertas Hangat',
      listeners: 9,
      accentHex: 0xFF2563EB,
    ),
    ListenRoom(
      id: 'rm_4',
      code: 'SENJA4',
      title: 'Jalan Pulang Santai',
      hostName: 'Alya',
      trackTitle: 'Senja di Jalan Pulang',
      trackArtist: 'Nusa Indie Project',
      listeners: 7,
      accentHex: 0xFF4B2A8C,
    ),
  ];

  List<RoomChatMessage> _messages = const [
    RoomChatMessage(
      id: 'm1',
      sender: 'Raka',
      text: 'Yang lagi ngerjain tugas masuk sini aja, lo-fi non-stop.',
      timeLabel: '18.42',
    ),
    RoomChatMessage(
      id: 'm2',
      sender: 'Nadia',
      text: 'Enak banget transisi lagunya pas pakai mode Jernih.',
      timeLabel: '18.47',
    ),
    RoomChatMessage(
      id: 'm3',
      sender: 'Dimas',
      text: 'Gas ikut dengar bareng sampai jam 10 malam.',
      timeLabel: '18.55',
    ),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(_syncFromWorker);
  }

  Future<void> _syncFromWorker() async {
    final api = ref.read(sonaraSettingsProvider).apiBaseUrl.trim();
    if (api.isEmpty) return;
    setState(() => _loadingRemote = true);
    try {
      final base = api.replaceAll(RegExp(r'/+$'), '');
      final res = await _dio.get('$base/api/rooms');
      final data = res.data as Map<String, dynamic>?;
      final remoteRooms = (data?['rooms'] as List?) ?? const [];
      final remoteMsgs = (data?['messages'] as List?) ?? const [];
      if (remoteRooms.isNotEmpty && mounted) {
        const colors = [0xFFFF7A1A, 0xFF169E74, 0xFF2563EB, 0xFF4B2A8C];
        setState(() {
          _rooms = List.generate(remoteRooms.length, (i) {
            final r = remoteRooms[i] as Map;
            return ListenRoom(
              id: r['id']?.toString() ?? 'rm_$i',
              code: r['code']?.toString() ?? 'SONARA',
              title: r['title']?.toString() ?? 'Ruang Sonara',
              hostName: r['host_name']?.toString() ?? 'Host',
              trackTitle: r['current_track_title']?.toString() ?? '',
              trackArtist: r['current_track_artist']?.toString() ?? '',
              listeners: (r['listener_count'] as num?)?.toInt() ?? 1,
              accentHex: colors[i % colors.length],
            );
          });
        });
      }
      if (remoteMsgs.isNotEmpty && mounted) {
        setState(() {
          _messages = remoteMsgs.map((m) {
            final mm = m as Map;
            return RoomChatMessage(
              id: mm['id']?.toString() ?? '',
              sender: mm['sender_name']?.toString() ?? 'Pengguna',
              text: mm['message']?.toString() ?? '',
              timeLabel: 'Baru saja',
            );
          }).toList();
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingRemote = false);
  }

  Future<void> _createRoomDialog() async {
    final titleCtrl = TextEditingController();
    final created = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buka ruang baru'),
        content: TextField(
          controller: titleCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Contoh: Belajar Kalkulus Bareng',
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
    if (created == null || created.isEmpty) return;

    final track = ref.read(audioEngineProvider).currentTrack;
    final newRoom = ListenRoom(
      id: 'rm_${DateTime.now().millisecondsSinceEpoch}',
      code: 'SN${DateTime.now().millisecond.toString().padLeft(3, '0')}',
      title: created,
      hostName: 'Kamu',
      trackTitle: track?.title ?? 'Fokus Tengah Malam',
      trackArtist: track?.artist ?? 'Sonara',
      listeners: 1,
      accentHex: track?.accentHex ?? 0xFFFF7A1A,
    );
    setState(() {
      _rooms = [newRoom, ..._rooms];
      _joinedRoomId = newRoom.id;
    });

    final api = ref.read(sonaraSettingsProvider).apiBaseUrl.trim();
    if (api.isNotEmpty) {
      try {
        final base = api.replaceAll(RegExp(r'/+$'), '');
        await _dio.post('$base/api/rooms', data: {
          'title': newRoom.title,
          'hostName': 'Kamu',
          'trackTitle': newRoom.trackTitle,
          'trackArtist': newRoom.trackArtist,
        });
      } catch (_) {}
    }
  }

  Future<void> _sendMessage() async {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty) return;
    _chatCtrl.clear();
    final now = DateTime.now();
    final label =
        '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}';
    setState(() {
      _messages = [
        ..._messages,
        RoomChatMessage(
          id: 'm_${now.millisecondsSinceEpoch}',
          sender: 'Kamu',
          text: text,
          timeLabel: label,
        ),
      ];
    });

    final api = ref.read(sonaraSettingsProvider).apiBaseUrl.trim();
    if (api.isNotEmpty) {
      try {
        final base = api.replaceAll(RegExp(r'/+$'), '');
        await _dio.post('$base/api/rooms/messages', data: {
          'roomId': _joinedRoomId ?? 'general',
          'senderName': 'Kamu',
          'message': text,
        });
      } catch (_) {}
    }
  }

  void _joinByCode() {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.isEmpty) return;
    final match = _rooms.where((r) => r.code.toUpperCase() == code);
    if (match.isNotEmpty) {
      setState(() => _joinedRoomId = match.first.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bergabung ke ruang ${match.first.title}')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kode ruang "$code" tidak ditemukan.')),
      );
    }
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _chatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDesktop = MediaQuery.of(context).size.width >= 1024;
    final totalListeners =
        _rooms.fold<int>(0, (sum, r) => sum + r.listeners);

    final roomsPanel = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Dengar Bersama',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: isDesktop ? 32 : 24,
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(width: 12),
            if (_loadingRemote)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: _createRoomDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Buka ruang'),
            ),
            SizedBox(
              width: 240,
              child: TextField(
                controller: _codeCtrl,
                onSubmitted: (_) => _joinByCode(),
                decoration: InputDecoration(
                  hintText: 'Kode atau tautan ruang',
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    onPressed: _joinByCode,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Text(
              'Ruang aktif',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 8),
            Text(
              '${_rooms.length} ruang',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _rooms.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isDesktop ? 2 : 1,
            mainAxisExtent: 152,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
          ),
          itemBuilder: (_, i) {
            final room = _rooms[i];
            final joined = _joinedRoomId == room.id;
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: alphaColor(scheme.surface, 0.88),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: joined
                      ? scheme.primary
                      : Theme.of(context).dividerColor,
                  width: joined ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 84,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(room.accentHex),
                          alphaColor(Color(room.accentHex), 0.45),
                        ],
                      ),
                    ),
                    child: const Icon(
                      Icons.headphones_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              room.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${room.trackTitle} · ${room.trackArtist}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${room.listeners} mendengarkan · ${room.code}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                            ),
                            FilledButton.tonal(
                              onPressed: () {
                                setState(() => _joinedRoomId =
                                    joined ? null : room.id);
                              },
                              child: Text(joined ? 'Keluar' : 'Gabung'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );

    final chatPanel = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: alphaColor(scheme.surface, 0.90),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Obrolan umum',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF10B981),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$totalListeners aktif',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final m = _messages[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            m.sender,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            m.timeLabel,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(m.text, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chatCtrl,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: const InputDecoration(
                    hintText: 'Tulis pesan...',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sendMessage,
                icon: const Icon(Icons.send_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );

    if (!isDesktop) {
      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
          children: [
            roomsPanel,
            const SizedBox(height: 18),
            SizedBox(height: 360, child: chatPanel),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(92, 74, 24, 96),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 7,
            child: SingleChildScrollView(child: roomsPanel),
          ),
          const SizedBox(width: 20),
          SizedBox(width: 320, child: chatPanel),
        ],
      ),
    );
  }
}
