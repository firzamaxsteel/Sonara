import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_tokens.dart';

/// Campur Lagu (terinspirasi Spotify Mix & Apple Music AutoMix):
/// Deck A/B dengan BPM & Camelot Key, sinkronisasi BPM, dan editor overlap waveform.
class MixLabSheet extends ConsumerStatefulWidget {
  const MixLabSheet({super.key});

  @override
  ConsumerState<MixLabSheet> createState() => _MixLabSheetState();
}

class _MixLabSheetState extends ConsumerState<MixLabSheet> {
  String _preset = 'AutoMix';
  bool _bpmSync = true;
  double _crossfadeSec = 6.0;
  bool _isPreviewing = false;

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final tracks = audio.library;
    final deckA = tracks.isNotEmpty ? tracks.first : null;
    final deckB = tracks.length > 1 ? tracks[1] : deckA;

    return Scaffold(
      backgroundColor: const Color(0xFF0E1015),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Campur Lagu', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Transisi $_preset disimpan ke Pustaka')),
              );
            },
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _deckCard(
                  label: 'DECK A',
                  title: deckA?.title ?? 'Fokus Tengah Malam',
                  meta: '94 BPM · 8A',
                  color: const Color(0xFFD97706),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _deckCard(
                  label: 'DECK B',
                  title: deckB?.title ?? 'Hujan di Perpustakaan',
                  meta: '92 BPM · 8A',
                  color: const Color(0xFF0284C7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: alphaColor(Colors.white, 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: alphaColor(Colors.white, 0.14)),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: Color(0xFF34D399), size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Harmoni 8A Cocok · Selisih 2 BPM',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                Switch(
                  value: _bpmSync,
                  activeThumbColor: const Color(0xFF34D399),
                  onChanged: (v) => setState(() => _bpmSync = v),
                ),
                const Text('BPM Sync', style: TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 140,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: alphaColor(Colors.white, 0.06),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: alphaColor(Colors.white, 0.12)),
            ),
            child: CustomPaint(
              painter: _DualWaveformPainter(
                crossfadeRatio: (_crossfadeSec / 12.0).clamp(0.15, 0.85),
                preset: _preset,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['AutoMix', 'Fade', 'Rise', 'Bass Swap'].map((p) {
              final active = _preset == p;
              return ChoiceChip(
                label: Text(p),
                selected: active,
                onSelected: (_) => setState(() => _preset = p),
                selectedColor: Colors.white,
                labelStyle: TextStyle(
                  color: active ? const Color(0xFF0E1015) : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
                backgroundColor: alphaColor(Colors.white, 0.10),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Durasi Overlap Transisi', style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text('${_crossfadeSec.toStringAsFixed(1)} dtk', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ],
          ),
          Slider(
            value: _crossfadeSec,
            min: 2,
            max: 12,
            divisions: 20,
            activeColor: Colors.white,
            onChanged: (v) => setState(() => _crossfadeSec = v),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF0E1015),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            onPressed: () => setState(() => _isPreviewing = !_isPreviewing),
            icon: Icon(_isPreviewing ? Icons.pause_rounded : Icons.play_arrow_rounded),
            label: Text(_isPreviewing ? 'Hentikan Pratinjau' : 'Putar Pratinjau Transisi'),
          ),
        ],
      ),
    );
  }

  Widget _deckCard({required String label, required String title, required String meta, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: alphaColor(color, 0.18),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: alphaColor(color, 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 4),
          Text(meta, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }
}

class _DualWaveformPainter extends CustomPainter {
  final double crossfadeRatio;
  final String preset;

  const _DualWaveformPainter({required this.crossfadeRatio, required this.preset});

  @override
  void paint(Canvas canvas, Size size) {
    final pA = Paint()..color = const Color(0xFFF59E0B)..strokeWidth = 3..strokeCap = StrokeCap.round;
    final pB = Paint()..color = const Color(0xFF38BDF8)..strokeWidth = 3..strokeCap = StrokeCap.round;
    const bars = 36;
    for (int i = 0; i < bars; i++) {
      final x = (i / (bars - 1)) * size.width;
      final hA = (math.sin(i * 0.65).abs() * 0.55 + 0.25) * (size.height * 0.42);
      final hB = (math.cos(i * 0.55).abs() * 0.55 + 0.25) * (size.height * 0.42);
      final fadeA = i < bars * 0.65 ? 1.0 : (1.0 - ((i - bars * 0.65) / (bars * 0.35))).clamp(0.15, 1.0);
      final fadeB = i > bars * 0.35 ? 1.0 : (i / (bars * 0.35)).clamp(0.15, 1.0);
      canvas.drawLine(Offset(x, size.height * 0.32 - hA * fadeA * 0.5), Offset(x, size.height * 0.32 + hA * fadeA * 0.5), pA);
      canvas.drawLine(Offset(x, size.height * 0.72 - hB * fadeB * 0.5), Offset(x, size.height * 0.72 + hB * fadeB * 0.5), pB);
    }
    final curvePaint = Paint()
      ..color = alphaColor(Colors.white, 0.75)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(size.width * 0.25, size.height * 0.82)
      ..cubicTo(
        size.width * (0.25 + crossfadeRatio * 0.3),
        size.height * 0.82,
        size.width * (0.75 - crossfadeRatio * 0.3),
        size.height * 0.18,
        size.width * 0.75,
        size.height * 0.18,
      );
    canvas.drawPath(path, curvePaint);
  }

  @override
  bool shouldRepaint(covariant _DualWaveformPainter oldDelegate) =>
      oldDelegate.crossfadeRatio != crossfadeRatio || oldDelegate.preset != preset;
}

/// Dengar Bersama (terinspirasi Spotify Jam & Apple Music SharePlay):
/// QR Gabung Cepat, salin kode ruang, izin host untuk tamu, dan reaksi emoji.
class ListenTogetherSheet extends ConsumerStatefulWidget {
  const ListenTogetherSheet({super.key});

  @override
  ConsumerState<ListenTogetherSheet> createState() => _ListenTogetherSheetState();
}

class _ListenTogetherSheetState extends ConsumerState<ListenTogetherSheet> {
  final String _roomCode = 'SNR-4821';
  bool _showQr = false;
  bool _allowGuestControl = true;
  int _skipVotes = 1;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sonaraSettingsProvider);
    final p = SonaraPalette.resolve(
      preset: settings.colorPreset,
      mode: settings.brightnessMode,
      systemBrightness: MediaQuery.platformBrightnessOf(context),
    );

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.textPrimary,
        title: const Text('Dengar Bersama', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kode Ruang Aktif', style: TextStyle(color: p.textSecondary, fontSize: 12)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(_roomCode, style: TextStyle(color: p.textPrimary, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                    const Spacer(),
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
                      label: Text(_showQr ? 'Tutup QR' : 'QR'),
                    ),
                  ],
                ),
                if (_showQr) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: QrImageView(
                        data: 'sonara://jam/$_roomCode',
                        version: QrVersions.auto,
                        size: 160,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            tileColor: p.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text('Izinkan tamu ganti lagu & antrean', style: TextStyle(color: p.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text('Kontrol host ala Spotify Jam', style: TextStyle(color: p.textSecondary, fontSize: 12)),
            value: _allowGuestControl,
            onChanged: (v) => setState(() => _allowGuestControl = v),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text('Vote lewati lagu saat ini', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                ),
                FilledButton.tonal(
                  onPressed: () => setState(() => _skipVotes = (_skipVotes % 3) + 1),
                  child: Text('Skip ($_skipVotes/3)'),
                ),
              ],
            ),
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
