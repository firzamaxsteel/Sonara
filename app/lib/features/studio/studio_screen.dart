import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/services/audio_engine_service.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../../core/theme/sonara_ui.dart';
import '../desktop/desktop_experience.dart' show SonaraArtworkBox;

/// Campur Lagu (AutoMix Studio):
/// Deck A/B dengan sinkronisasi BPM, kurva overlap interaktif, dan pratinjau hidup.
class MixLabSheet extends ConsumerStatefulWidget {
  const MixLabSheet({super.key});

  @override
  ConsumerState<MixLabSheet> createState() => _MixLabSheetState();
}

class _MixLabSheetState extends ConsumerState<MixLabSheet>
    with SingleTickerProviderStateMixin {
  String _preset = 'AutoMix';
  bool _bpmSync = true;
  double _crossfadeSec = 6.0;
  late final AnimationController _previewCtrl;

  @override
  void initState() {
    super.initState();
    _previewCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {});
        }
      });
  }

  @override
  void dispose() {
    _previewCtrl.dispose();
    super.dispose();
  }

  void _togglePreview() {
    HapticFeedback.lightImpact();
    setState(() {
      if (_previewCtrl.isAnimating) {
        _previewCtrl.stop();
      } else {
        _previewCtrl.duration =
            Duration(milliseconds: (_crossfadeSec * 1000).round());
        _previewCtrl.forward(from: 0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final notifier = ref.read(audioEngineProvider.notifier);
    final tracks = audio.library;
    final deckA = tracks.isNotEmpty ? tracks.first : null;
    final deckB = tracks.length > 1 ? tracks[1] : deckA;
    final isPreviewing = _previewCtrl.isAnimating;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0D13),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text(
          'Campur Lagu',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
        ),
        actions: [
          TextButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Transisi $_preset (${_crossfadeSec.toStringAsFixed(1)} dtk) disimpan',
                  ),
                ),
              );
            },
            child: const Text(
              'Simpan',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: _deckCard(
                  label: 'Deck A',
                  track: deckA,
                  fallbackTitle: 'Fokus Tengah Malam',
                  meta: '94 BPM · Kunci 8A',
                  color: const Color(0xFFD97706),
                  onTap: deckA == null ? null : () => notifier.playTrack(deckA),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _deckCard(
                  label: 'Deck B',
                  track: deckB,
                  fallbackTitle: 'Hujan di Perpustakaan',
                  meta: _bpmSync ? '94 BPM · Kunci 8A' : '92 BPM · Kunci 8A',
                  color: const Color(0xFF0284C7),
                  onTap: deckB == null ? null : () => notifier.playTrack(deckB),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: alphaColor(Colors.white, 0.07),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: alphaColor(Colors.white, 0.12)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.graphic_eq_rounded,
                  color: Color(0xFF34D399),
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _bpmSync
                        ? 'Tempo dikunci di 94 BPM · Harmoni 8A selaras'
                        : 'Tempo asli · Selisih 2 BPM',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: SonaraType.tabular,
                    ),
                  ),
                ),
                Switch(
                  value: _bpmSync,
                  activeThumbColor: const Color(0xFF34D399),
                  onChanged: (v) => setState(() => _bpmSync = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Live Dual-Deck Crossfade Waveform Stage
          Container(
            height: 156,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: alphaColor(Colors.white, 0.05),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: alphaColor(Colors.white, 0.11)),
            ),
            child: AnimatedBuilder(
              animation: _previewCtrl,
              builder: (_, __) => CustomPaint(
                painter: _DualWaveformPainter(
                  crossfadeRatio: (_crossfadeSec / 12.0).clamp(0.15, 0.85),
                  preset: _preset,
                  playhead: _previewCtrl.isAnimating ? _previewCtrl.value : null,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          const SizedBox(height: 16),

          SonaraSegmented<String>(
            onDark: true,
            segments: const [
              ('AutoMix', 'AutoMix'),
              ('Fade', 'Fade'),
              ('Rise', 'Rise'),
              ('Bass Swap', 'Bass'),
            ],
            value: _preset,
            onChanged: (v) => setState(() => _preset = v),
          ),
          const SizedBox(height: 18),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Durasi Overlap Transisi',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              Text(
                '${_crossfadeSec.toStringAsFixed(1)} dtk',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontFeatures: SonaraType.tabular,
                ),
              ),
            ],
          ),
          Slider(
            value: _crossfadeSec,
            min: 2,
            max: 12,
            divisions: 20,
            activeColor: Colors.white,
            inactiveColor: Colors.white24,
            onChanged: (v) => setState(() => _crossfadeSec = v),
          ),
          const SizedBox(height: 12),

          SonaraPressable(
            onTap: _togglePreview,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF0B0D13),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _togglePreview,
              icon: Icon(
                isPreviewing ? Icons.stop_rounded : Icons.play_arrow_rounded,
              ),
              label: Text(
                isPreviewing
                    ? 'Hentikan Pratinjau'
                    : 'Putar Pratinjau Transisi',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _deckCard({
    required String label,
    required SonaraTrack? track,
    required String fallbackTitle,
    required String meta,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return SonaraPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: alphaColor(color, 0.16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: alphaColor(color, 0.42)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 34,
                  height: 34,
                  child: SonaraArtworkBox(
                    artworkUrl: track?.artworkUrl,
                    accentHex: track?.accentHex ?? color.toARGB32(),
                    borderRadius: 8,
                    iconSize: 16,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: Color.lerp(color, Colors.white, 0.35),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              track?.title ?? fallbackTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              meta,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11.5,
                fontFeatures: SonaraType.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DualWaveformPainter extends CustomPainter {
  final double crossfadeRatio;
  final String preset;
  final double? playhead;

  const _DualWaveformPainter({
    required this.crossfadeRatio,
    required this.preset,
    this.playhead,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pA = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final pB = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    const bars = 38;
    for (int i = 0; i < bars; i++) {
      final x = (i / (bars - 1)) * size.width;
      final hA =
          (math.sin(i * 0.65).abs() * 0.55 + 0.25) * (size.height * 0.42);
      final hB =
          (math.cos(i * 0.55).abs() * 0.55 + 0.25) * (size.height * 0.42);
      final fadeA = i < bars * 0.65
          ? 1.0
          : (1.0 - ((i - bars * 0.65) / (bars * 0.35))).clamp(0.15, 1.0);
      final fadeB =
          i > bars * 0.35 ? 1.0 : (i / (bars * 0.35)).clamp(0.15, 1.0);
      canvas.drawLine(
        Offset(x, size.height * 0.30 - hA * fadeA * 0.5),
        Offset(x, size.height * 0.30 + hA * fadeA * 0.5),
        pA,
      );
      canvas.drawLine(
        Offset(x, size.height * 0.72 - hB * fadeB * 0.5),
        Offset(x, size.height * 0.72 + hB * fadeB * 0.5),
        pB,
      );
    }

    final curvePaint = Paint()
      ..color = alphaColor(Colors.white, 0.78)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(size.width * 0.22, size.height * 0.82)
      ..cubicTo(
        size.width * (0.22 + crossfadeRatio * 0.32),
        size.height * 0.82,
        size.width * (0.78 - crossfadeRatio * 0.32),
        size.height * 0.18,
        size.width * 0.78,
        size.height * 0.18,
      );
    canvas.drawPath(path, curvePaint);

    if (playhead != null) {
      final px = (playhead!.clamp(0.0, 1.0)) * size.width;
      canvas.drawLine(
        Offset(px, 0),
        Offset(px, size.height),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DualWaveformPainter oldDelegate) =>
      oldDelegate.crossfadeRatio != crossfadeRatio ||
      oldDelegate.preset != preset ||
      oldDelegate.playhead != playhead;
}

/// Dengar Bersama (SharePlay / Jam Mobile Sheet):
/// QR Gabung Cepat, salin kode ruang, izin host untuk tamu, dan vote skip.
class ListenTogetherSheet extends ConsumerStatefulWidget {
  const ListenTogetherSheet({super.key});

  @override
  ConsumerState<ListenTogetherSheet> createState() =>
      _ListenTogetherSheetState();
}

class _ListenTogetherSheetState extends ConsumerState<ListenTogetherSheet> {
  final String _roomCode = 'SNR-4821';
  bool _showQr = false;
  bool _allowGuestControl = true;
  int _skipVotes = 1;

  @override
  Widget build(BuildContext context) {
    final c = SonaraColors.of(context);
    final audio = ref.watch(audioEngineProvider);
    final track = audio.currentTrack;

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: AppBar(
        backgroundColor: c.canvas,
        foregroundColor: c.ink,
        title: const Text(
          'Dengar Bersama',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
        children: [
          SonaraGroup(
            padding: const EdgeInsets.all(18),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kode Ruang Aktif',
                          style: SonaraType.caption(c.sub),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _roomCode,
                          style: TextStyle(
                            color: c.ink,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            fontFeatures: SonaraType.tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _roomCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Kode ruang disalin')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Salin'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () => setState(() => _showQr = !_showQr),
                    icon: const Icon(Icons.qr_code_rounded, size: 16),
                    label: Text(_showQr ? 'Tutup' : 'QR'),
                  ),
                ],
              ),
              if (track != null) ...[
                const SizedBox(height: 14),
                Divider(height: 1, color: c.hairline),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: SonaraArtworkBox(
                        artworkUrl: track.artworkUrl,
                        accentHex: track.accentHex,
                        borderRadius: 9,
                        iconSize: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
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
                            'Sedang disiarkan · ${track.artist}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SonaraType.rowSub(c.sub),
                          ),
                        ],
                      ),
                    ),
                    SonaraMiniEqBars(
                      isPlaying: audio.isPlaying,
                      color: c.accent,
                      size: 15,
                    ),
                  ],
                ),
              ],
              AnimatedSize(
                duration: SonaraMotion.open,
                curve: SonaraMotion.smoothOut,
                child: _showQr
                    ? Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: QrImageView(
                              data: 'sonara://jam/$_roomCode',
                              version: QrVersions.auto,
                              size: 164,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SonaraGroup(
            children: [
              SwitchListTile(
                title: Text(
                  'Izinkan tamu kelola antrean',
                  style: SonaraType.rowTitle(c.ink),
                ),
                subtitle: Text(
                  'Teman yang bergabung bisa menambah & menggeser lagu',
                  style: SonaraType.rowSub(c.sub),
                ),
                value: _allowGuestControl,
                onChanged: (v) => setState(() => _allowGuestControl = v),
              ),
              Divider(height: 1, color: c.hairline),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Suara lewati lagu',
                            style: SonaraType.rowTitle(c.ink),
                          ),
                          Text(
                            'Otomatis ganti saat mencapai 3 suara',
                            style: SonaraType.rowSub(c.sub),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        if (_skipVotes >= 2) {
                          ref.read(audioEngineProvider.notifier).playNext();
                          setState(() => _skipVotes = 0);
                        } else {
                          setState(() => _skipVotes++);
                        }
                      },
                      child: Text(
                        'Vote ($_skipVotes/3)',
                        style: const TextStyle(fontFeatures: SonaraType.tabular),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Alias agar pemanggil lama tetap kompatibel menuju Campur Lagu.
class StudioScreen extends MixLabSheet {
  const StudioScreen({super.key});
}
