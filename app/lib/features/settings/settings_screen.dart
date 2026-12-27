import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/local_storage_service.dart';
import '../../core/services/update_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_tokens.dart';
import '../desktop/desktop_settings_view.dart';
import '../study/study_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _apiCtrl;
  String _updateStatus = 'Versi ${UpdateService.currentVersion}';

  @override
  void initState() {
    super.initState();
    _apiCtrl = TextEditingController(
      text: ref.read(sonaraSettingsProvider).apiBaseUrl,
    );
  }

  @override
  void dispose() {
    _apiCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkUpdates() async {
    setState(() => _updateStatus = 'Memeriksa rilis terbaru...');
    final info = await UpdateService.checkForUpdates(_apiCtrl.text.trim());
    if (!mounted) return;
    if (info == null) {
      setState(() => _updateStatus =
          'Offline / API belum diisi (v${UpdateService.currentVersion})');
      return;
    }
    setState(() => _updateStatus = info.hasUpdate
        ? 'Tersedia v${info.version} • ${info.changelog}'
        : 'Sudah versi terbaru (v${UpdateService.currentVersion})');
    if (info.hasUpdate && info.downloadUrl.isNotEmpty) {
      await UpdateService.openDownloadUrl(info.downloadUrl);
    }
  }

  Future<void> _exportBackup() async {
    final jsonStr = await LocalStorageService.exportAllBackupJson();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cadangan Lokal Sonara'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: SelectableText(
              jsonStr,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).size.width >= 900) {
      return const DesktopSettingsView();
    }
    final settings = ref.watch(sonaraSettingsProvider);
    final notifier = ref.read(sonaraSettingsProvider.notifier);
    final session = ref.watch(authSessionProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
        actions: [
          TextButton(
            onPressed: () => notifier.resetDefaults(),
            child: const Text('Reset'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
        children: [
          _sectionCard(
            context,
            title: 'Tema Visual',
            children: [
              Row(
                children: [
                  for (final item in const [
                    (mode: SonaraBrightnessMode.dark, label: 'Gelap', bg: Color(0xFF141824), fg: Colors.white),
                    (mode: SonaraBrightnessMode.light, label: 'Terang', bg: Color(0xFFF7F2EA), fg: Color(0xFF1C2B5A)),
                    (mode: SonaraBrightnessMode.auto, label: 'Ikuti Sistem', bg: Color(0xFF2B3348), fg: Colors.white),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => notifier.update(settings.copyWith(brightnessMode: item.mode)),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: item.bg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: settings.brightnessMode == item.mode
                                    ? scheme.primary
                                    : Theme.of(context).dividerColor,
                                width: settings.brightnessMode == item.mode ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: alphaColor(item.fg, 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item.label,
                                  style: TextStyle(
                                    color: item.fg,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          _sectionCard(
            context,
            title: 'Akun & Pembaruan',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: scheme.primary,
                  child: const Icon(Icons.person_rounded, color: Colors.white),
                ),
                title: Text(session.displayName),
                subtitle: Text(
                  '${session.handle} • Peran: ${session.roleLabel} (Server-Verified)',
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _exportBackup,
                    icon: const Icon(Icons.backup_rounded, size: 18),
                    label: const Text('Cadangkan JSON'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _checkUpdates,
                    icon: const Icon(Icons.system_update_alt_rounded, size: 18),
                    label: const Text('Cek Pembaruan'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(_updateStatus, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),

          _sectionCard(
            context,
            title: 'Tema (60-30-10)',
            children: [
              Text('Mode Kecerahan',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SonaraBrightnessMode.values
                    .map(
                      (m) => ChoiceChip(
                        label: Text(brightnessLabel(m)),
                        selected: settings.brightnessMode == m,
                        onSelected: (_) =>
                            notifier.update(settings.copyWith(brightnessMode: m)),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              Text('Preset Warna Ruang Belajar & Musik',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SonaraColorPreset.values
                    .map(
                      (p) => ChoiceChip(
                        label: Text(presetLabel(p)),
                        selected: settings.colorPreset == p,
                        onSelected: (_) =>
                            notifier.update(settings.copyWith(colorPreset: p)),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              Text('Cahaya Sampul (Cover Glow)',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              SegmentedButton<SonaraCoverGlow>(
                segments: const [
                  ButtonSegment(value: SonaraCoverGlow.off, label: Text('Mati')),
                  ButtonSegment(
                      value: SonaraCoverGlow.subtle, label: Text('Tipis')),
                  ButtonSegment(
                      value: SonaraCoverGlow.full, label: Text('Penuh')),
                ],
                selected: {settings.coverGlow},
                onSelectionChanged: (s) =>
                    notifier.update(settings.copyWith(coverGlow: s.first)),
              ),
              const SizedBox(height: 10),
              Text(
                'Ukuran Teks (${(settings.fontScale * 100).round()}%)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Slider(
                value: settings.fontScale.clamp(0.85, 1.25),
                min: 0.85,
                max: 1.25,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(fontScale: v)),
              ),
            ],
          ),

          _sectionCard(
            context,
            title: 'Dynamic Island (Aktif di Peta & Latar Belakang)',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aktifkan Dynamic Island'),
                subtitle: const Text(
                    'Otomatis menggantikan kartu lagu bawah saat membuka Peta'),
                value: settings.dynamicIslandEnabled,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(dynamicIslandEnabled: v)),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['Malam', 'Siang', 'Embun', 'Kristal', 'Senja']
                    .map(
                      (p) => ChoiceChip(
                        label: Text(p),
                        selected: settings.dynamicIslandPreset == p,
                        onSelected: (_) => notifier
                            .update(settings.copyWith(dynamicIslandPreset: p)),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'Kartu', label: Text('Kartu')),
                  ButtonSegment(value: 'Mengambang', label: Text('Mengambang')),
                  ButtonSegment(value: 'Minimal', label: Text('Minimal')),
                ],
                selected: {settings.diCardStyle},
                onSelectionChanged: (s) =>
                    notifier.update(settings.copyWith(diCardStyle: s.first)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Cahaya tepi (Rim Light)'),
                value: settings.diRimLight,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(diRimLight: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tampilkan sampul di kapsul'),
                value: settings.diShowCover,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(diShowCover: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tampilkan indikator EQ'),
                value: settings.diShowEq,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(diShowEq: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tempel di tepi atas'),
                value: settings.diDockTop,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(diDockTop: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Putar sampul saat lagu berjalan'),
                value: settings.diCoverSpin,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(diCoverSpin: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Geser kapsul untuk ganti lagu'),
                value: settings.diSwipeTrack,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(diSwipeTrack: v)),
              ),
              Text(
                'Jarak dari tepi atas (${settings.diOffsetY.round()} px)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Slider(
                value: settings.diOffsetY.clamp(0, 24),
                min: 0,
                max: 24,
                divisions: 12,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(diOffsetY: v)),
              ),
              Text(
                'Kelengkungan sudut (${settings.diRadiusDp >= 22 ? 'Kapsul' : '${settings.diRadiusDp.round()} dp'})',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Slider(
                value: settings.diRadiusDp.clamp(4, 24),
                min: 4,
                max: 24,
                divisions: 20,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(diRadiusDp: v)),
              ),
            ],
          ),

          _sectionCard(
            context,
            title: 'Peta & RideCheck',
            children: [
              Text('Suara Navigasi Peta',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'on', label: Text('Aktif')),
                  ButtonSegment(value: 'alerts', label: Text('Peringatan')),
                  ButtonSegment(value: 'off', label: Text('Mati')),
                ],
                selected: {settings.mapVoice},
                onSelectionChanged: (s) =>
                    notifier.update(settings.copyWith(mapVoice: s.first)),
              ),
              const SizedBox(height: 12),
              Text('Gaya Layer Peta',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'dark', label: Text('Gelap')),
                  ButtonSegment(value: 'standard', label: Text('Standar')),
                  ButtonSegment(value: 'satellite', label: Text('Satelit')),
                ],
                selected: {settings.mapLayer},
                onSelectionChanged: (s) =>
                    notifier.update(settings.copyWith(mapLayer: s.first)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto-Track perjalanan RideCheck'),
                value: settings.rideAutoTrack,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(rideAutoTrack: v)),
              ),
            ],
          ),

          _sectionCard(
            context,
            title: 'Tampilan & Navigasi',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Jam Ambient di layar Desktop'),
                value: settings.deskAmbientClock,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(deskAmbientClock: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ciutkan bilah bawah saat digulir'),
                value: settings.collapseBarOnScroll,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(collapseBarOnScroll: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mini-player efek kaca'),
                value: settings.glassMiniPlayer,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(glassMiniPlayer: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tampilkan tombol loncat Ke Reff'),
                value: settings.showReffMarker,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(showReffMarker: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Gerakan lentur gaya iOS'),
                value: settings.iosStyleMotion,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(iosStyleMotion: v)),
              ),
            ],
          ),

          _sectionCard(
            context,
            title: 'Lirik',
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'baris', label: Text('Gaya Baris')),
                  ButtonSegment(value: 'chat', label: Text('Gaya Chat')),
                ],
                selected: {settings.lyricsStyle},
                onSelectionChanged: (s) =>
                    notifier.update(settings.copyWith(lyricsStyle: s.first)),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'kiri', label: Text('Kiri')),
                  ButtonSegment(value: 'tengah', label: Text('Tengah')),
                  ButtonSegment(value: 'kanan', label: Text('Kanan')),
                ],
                selected: {settings.lyricsAlign},
                onSelectionChanged: (s) =>
                    notifier.update(settings.copyWith(lyricsAlign: s.first)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Duet 2 sisi (penyanyi kedua rata kanan)'),
                value: settings.dualSideDuet,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(dualSideDuet: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Redupkan baris yang belum aktif'),
                value: settings.dimOtherLines,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(dimOtherLines: v)),
              ),
            ],
          ),

          _sectionCard(
            context,
            title: 'Performa (${settings.activeEffectCount}/9 efek aktif)',
            children: [
              Text('Hasil Tes Ponsel: ${settings.lastBenchmarkResult}',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(
                    onPressed: () => notifier.runDeviceBenchmark(),
                    child: const Text('Tes Ponsel'),
                  ),
                  OutlinedButton(
                    onPressed: () => notifier.applyLiteMode(),
                    child: const Text('Mode Hemat'),
                  ),
                  OutlinedButton(
                    onPressed: () => notifier.applyMaxPerformance(),
                    child: const Text('Maksimal'),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Blur kaca (Glass Blur)'),
                value: settings.glassBlur,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(glassBlur: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Lensa kaca (Glass Lens)'),
                value: settings.glassLens,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(glassLens: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Blur baris lirik'),
                value: settings.lyricsLineBlur,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(lyricsLineBlur: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sampul animasi'),
                value: settings.animatedCover,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(animatedCover: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Animasi mulus'),
                value: settings.smoothAnimations,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(smoothAnimations: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Refresh rate tinggi (120Hz)'),
                value: settings.highRefreshRate,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(highRefreshRate: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Kualitas gambar tinggi'),
                value: settings.highImageQuality,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(highImageQuality: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pramuat layar berikutnya'),
                value: settings.preloadScreens,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(preloadScreens: v)),
              ),
            ],
          ),

          _sectionCard(
            context,
            title: 'Pemutaran & Sinkronisasi Cloud',
            children: [
              Wrap(
                spacing: 8,
                children: ['Hemat', 'Seimbang', 'Jernih', 'Hi-Fi']
                    .map(
                      (q) => ChoiceChip(
                        label: Text(q),
                        selected: settings.audioQuality == q,
                        onSelected: (_) =>
                            notifier.update(settings.copyWith(audioQuality: q)),
                      ),
                    )
                    .toList(),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('AutoMix transisi antar lagu'),
                value: settings.autoMixEnabled,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(autoMixEnabled: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Prioritaskan USB DAC'),
                value: settings.prioritizeUsbDac,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(prioritizeUsbDac: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Smart Shuffle'),
                value: settings.smartShuffle,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(smartShuffle: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tetap putar saat aplikasi ditutup'),
                value: settings.keepPlayingWhenClosed,
                onChanged: (v) => notifier
                    .update(settings.copyWith(keepPlayingWhenClosed: v)),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _apiCtrl,
                decoration: const InputDecoration(
                  labelText: 'URL Cloudflare Worker API (Opsional)',
                  hintText: 'https://sonara-api.workers.dev',
                ),
                onSubmitted: (v) =>
                    notifier.update(settings.copyWith(apiBaseUrl: v.trim())),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  onPressed: () {
                    notifier.update(
                        settings.copyWith(apiBaseUrl: _apiCtrl.text.trim()));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('URL API tersimpan.')),
                    );
                  },
                  child: const Text('Simpan URL API'),
                ),
              ),
            ],
          ),
        ],
          ),
        ),
      ),
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}
