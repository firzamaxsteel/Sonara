import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/local_storage_service.dart';
import '../../core/services/update_dialog.dart';
import '../../core/services/update_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_tokens.dart';
import '../settings/auvalys_settings_widgets.dart';
import '../study/study_provider.dart';

class DesktopSettingsView extends ConsumerStatefulWidget {
  const DesktopSettingsView({super.key});

  @override
  ConsumerState<DesktopSettingsView> createState() =>
      _DesktopSettingsViewState();
}

class _DesktopSettingsViewState extends ConsumerState<DesktopSettingsView> {
  int _selectedCategory = 0;
  String _searchQuery = '';
  late final TextEditingController _apiCtrl;
  String _updateStatus = 'Versi ${UpdateService.currentVersion}';

  static const _categories = [
    (icon: Icons.play_circle_outline_rounded, label: 'Pemutaran'),
    (icon: Icons.lyrics_outlined, label: 'Lirik'),
    (icon: Icons.palette_outlined, label: 'Tampilan'),
    (icon: Icons.donut_large_rounded, label: 'Dynamic Island'),
    (icon: Icons.speed_rounded, label: 'Performa'),
    (icon: Icons.map_outlined, label: 'Peta & RideCheck'),
    (icon: Icons.tune_rounded, label: 'Umum'),
    (icon: Icons.storage_rounded, label: 'Data & Akun'),
  ];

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
          'Offline / server belum terhubung (v${UpdateService.currentVersion})');
      return;
    }
    setState(() => _updateStatus = info.hasUpdate
        ? 'Tersedia v${info.version}'
        : 'Sudah versi terbaru (v${UpdateService.currentVersion})');
    if (info.hasUpdate) {
      await showSonaraUpdateDialog(context, info);
    }
  }

  Future<void> _exportBackup() async {
    final jsonStr = await LocalStorageService.exportAllBackupJson();
    await ref.read(sonaraSettingsProvider.notifier).markBackupNow();
    if (!mounted) return;
    await Clipboard.setData(ClipboardData(text: jsonStr));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cadangan JSON disalin (${jsonStr.length} karakter).'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sonaraSettingsProvider);
    final notifier = ref.read(sonaraSettingsProvider.notifier);
    final session = ref.watch(authSessionProvider);
    final scheme = Theme.of(context).colorScheme;
    final q = _searchQuery.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
        actions: [
          TextButton(
            onPressed: notifier.resetDefaults,
            child: const Text('Reset standar'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 248,
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 24),
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Column(
              children: [
                TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: const InputDecoration(
                    hintText: 'Cari di pengaturan',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    itemCount: _categories.length,
                    itemBuilder: (_, i) {
                      final c = _categories[i];
                      if (q.isNotEmpty &&
                          !c.label.toLowerCase().contains(q)) {
                        return const SizedBox.shrink();
                      }
                      final active = _selectedCategory == i;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _selectedCategory = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.only(bottom: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: active
                                ? alphaColor(scheme.primary, 0.16)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                c.icon,
                                size: 18,
                                color: active
                                    ? scheme.primary
                                    : scheme.onSurface,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  c.label,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: active
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: active
                                        ? scheme.primary
                                        : scheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(32, 20, 32, 48),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: _buildCategoryContent(
                  context,
                  settings,
                  notifier,
                  session,
                  scheme,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryContent(
    BuildContext context,
    SonaraSettings s,
    SonaraSettingsNotifier n,
    dynamic session,
    ColorScheme scheme,
  ) {
    switch (_selectedCategory) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pemutaran & Equalizer',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Hemat', 'Seimbang', 'Jernih', 'Hi-Fi']
                  .map(
                    (q) => ChoiceChip(
                      label: Text(q),
                      selected: s.audioQuality == q,
                      onSelected: (_) => n.update(s.copyWith(audioQuality: q)),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
            EqualizerCurvePreview(preset: s.eqPreset, preampDb: s.eqPreampDb),
            const SizedBox(height: 12),
            AuvalysGroupCard(
              children: [
                AuvalysNavRow(
                  title: 'Di antara lagu',
                  valueText: s.betweenTracksMode,
                  onTap: () async {
                    final res = await showAuvalysOptionSheet<String>(
                      context,
                      title: 'Di antara lagu',
                      currentValue: s.betweenTracksMode,
                      options: const [
                        PickerOption(value: 'langsung', label: 'Langsung'),
                        PickerOption(value: 'crossfade_3', label: 'Crossfade 3d'),
                        PickerOption(value: 'crossfade_6', label: 'Crossfade 6d'),
                        PickerOption(value: 'automix', label: 'AutoMix'),
                      ],
                    );
                    if (res != null) {
                      n.update(s.copyWith(
                        betweenTracksMode: res,
                        autoMixEnabled: res == 'automix',
                      ));
                    }
                  },
                ),
                AuvalysNavRow(
                  title: 'Presisi Audio Keluar',
                  valueText: s.audioPrecision,
                  onTap: () async {
                    final res = await showAuvalysOptionSheet<String>(
                      context,
                      title: 'Presisi Audio Keluar',
                      currentValue: s.audioPrecision,
                      options: const [
                        PickerOption(value: '16-bit', label: '16-bit'),
                        PickerOption(value: '24-bit', label: '24-bit'),
                        PickerOption(value: '32-bit', label: '32-bit Float'),
                      ],
                    );
                    if (res != null) n.update(s.copyWith(audioPrecision: res));
                  },
                ),
                SwitchListTile(
                  title: const Text('Utamakan DAC USB'),
                  value: s.prioritizeUsbDac,
                  onChanged: (v) => n.update(s.copyWith(prioritizeUsbDac: v)),
                ),
                SwitchListTile(
                  title: const Text('Acak pintar (Smart Shuffle)'),
                  value: s.smartShuffle,
                  onChanged: (v) => n.update(s.copyWith(smartShuffle: v)),
                ),
              ],
            ),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lirik',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            LyricsLivePreviewCard(settings: s),
            AuvalysGroupCard(
              padding: const EdgeInsets.all(14),
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'baris', label: Text('Baris')),
                    ButtonSegment(value: 'chat', label: Text('Chat')),
                  ],
                  selected: {s.lyricsStyle},
                  onSelectionChanged: (v) =>
                      n.update(s.copyWith(lyricsStyle: v.first)),
                ),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'kiri', label: Text('Kiri')),
                    ButtonSegment(value: 'tengah', label: Text('Tengah')),
                    ButtonSegment(value: 'kanan', label: Text('Kanan')),
                  ],
                  selected: {s.lyricsAlign},
                  onSelectionChanged: (v) =>
                      n.update(s.copyWith(lyricsAlign: v.first)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Duet di dua sisi'),
                  value: s.dualSideDuet,
                  onChanged: (v) => n.update(s.copyWith(dualSideDuet: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Baris lain dibuat samar'),
                  value: s.dimOtherLines,
                  onChanged: (v) => n.update(s.copyWith(dimOtherLines: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Titik saat jeda'),
                  value: s.lyricsPauseDots,
                  onChanged: (v) => n.update(s.copyWith(lyricsPauseDots: v)),
                ),
              ],
            ),
          ],
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tampilan & Pemutar',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            AuvalysGroupCard(
              header: 'TAMPILAN PEMUTAR (3 MACAM CARD SONG)',
              padding: const EdgeInsets.all(14),
              children: [
                Row(
                  children: [
                    PlayerLayoutThumbnailCard(
                      layoutKey: 'tegak',
                      label: 'Tegak',
                      selected: s.playerLayout == 'tegak',
                      onTap: () => n.update(s.copyWith(playerLayout: 'tegak')),
                    ),
                    const SizedBox(width: 10),
                    PlayerLayoutThumbnailCard(
                      layoutKey: 'klasik',
                      label: 'Klasik',
                      selected: s.playerLayout == 'klasik',
                      onTap: () => n.update(s.copyWith(playerLayout: 'klasik')),
                    ),
                    const SizedBox(width: 10),
                    PlayerLayoutThumbnailCard(
                      layoutKey: 'kartu_kaca',
                      label: 'Kartu Kaca',
                      selected: s.playerLayout == 'kartu_kaca',
                      onTap: () =>
                          n.update(s.copyWith(playerLayout: 'kartu_kaca')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Gerak 3D pada Kartu Kaca'),
                  value: s.player3dMotion,
                  onChanged: (v) => n.update(s.copyWith(player3dMotion: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Jam Ambient di layar Desktop'),
                  value: s.deskAmbientClock,
                  onChanged: (v) => n.update(s.copyWith(deskAmbientClock: v)),
                ),
              ],
            ),
            AuvalysGroupCard(
              header: 'TEMA & PEMUTAR MINI',
              padding: const EdgeInsets.all(14),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: SonaraBrightnessMode.values
                      .map(
                        (m) => ChoiceChip(
                          label: Text(brightnessLabel(m)),
                          selected: s.brightnessMode == m,
                          onSelected: (_) =>
                              n.update(s.copyWith(brightnessMode: m)),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: SonaraColorPreset.values.map((p) {
                    final swatch = presetSwatchColor(p);
                    final selected = s.colorPreset == p;
                    return ChoiceChip(
                      avatar: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: swatch,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: selected ? 2.0 : 1.0,
                          ),
                        ),
                      ),
                      label: Text(presetLabel(p)),
                      selected: selected,
                      onSelected: (_) =>
                          n.update(s.copyWith(colorPreset: p)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                MiniPlayerMaterialPreview(material: s.miniPlayerMaterial),
                Wrap(
                  spacing: 8,
                  children: const [
                    ('kaca', 'Kaca'),
                    ('polos', 'Polos'),
                    ('warna_lagu', 'Warna lagu'),
                    ('sampul', 'Sampul'),
                    ('malam', 'Malam'),
                  ].map((item) {
                    return ChoiceChip(
                      label: Text(item.$2),
                      selected: s.miniPlayerMaterial == item.$1,
                      onSelected: (_) => n.update(s.copyWith(
                        miniPlayerMaterial: item.$1,
                        glassMiniPlayer: item.$1 == 'kaca',
                      )),
                    );
                  }).toList(),
                ),
              ],
            ),
          ],
        );

      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dynamic Island & Widget',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            DynamicIslandLivePreview(settings: s, showExpandedCard: true),
            AuvalysGroupCard(
              padding: const EdgeInsets.all(14),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aktifkan Dynamic Island'),
                  value: s.dynamicIslandEnabled,
                  onChanged: (v) =>
                      n.update(s.copyWith(dynamicIslandEnabled: v)),
                ),
                Wrap(
                  spacing: 8,
                  children: ['Malam', 'Siang', 'Embun', 'Kristal', 'Senja']
                      .map(
                        (p) => ChoiceChip(
                          label: Text(p),
                          selected: s.dynamicIslandPreset == p,
                          onSelected: (_) => n.applyDiPreset(p),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'batang', label: Text('Batang')),
                    ButtonSegment(value: 'gelombang', label: Text('Gelombang')),
                    ButtonSegment(value: 'titik', label: Text('Titik')),
                  ],
                  selected: {s.diEqShape},
                  onSelectionChanged: (v) =>
                      n.update(s.copyWith(diEqShape: v.first)),
                ),
                const SizedBox(height: 10),
                Slider(
                  value: s.diCapsuleWidthDp.clamp(180, 320),
                  min: 180,
                  max: 320,
                  onChanged: (v) => n.update(s.copyWith(diCapsuleWidthDp: v)),
                ),
              ],
            ),
          ],
        );

      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Performa',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            PerformanceBarsCard(settings: s),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: n.applyMaxPerformance,
                  child: const Text('Maksimal'),
                ),
                OutlinedButton(
                  onPressed: n.applyBalancedPerformance,
                  child: const Text('Seimbang'),
                ),
                OutlinedButton(
                  onPressed: n.applyLiteMode,
                  child: const Text('Mode Hemat (Lite)'),
                ),
                OutlinedButton(
                  onPressed: n.runDeviceBenchmark,
                  child: const Text('Tes Perangkat'),
                ),
              ],
            ),
          ],
        );

      case 5:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Peta & RideCheck',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: const [
                ('dark', 'Gelap'),
                ('standard', 'Standar'),
                ('satellite', 'Satelit'),
              ].map((l) {
                return ChoiceChip(
                  label: Text(l.$2),
                  selected: s.mapLayer == l.$1,
                  onSelected: (_) => n.update(s.copyWith(mapLayer: l.$1)),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Rekam RideCheck otomatis'),
              value: s.rideAutoTrack,
              onChanged: (v) => n.update(s.copyWith(rideAutoTrack: v)),
            ),
          ],
        );

      case 6:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Umum',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            AuvalysGroupCard(
              children: [
                SwitchListTile(
                  title: const Text('Sembunyikan lagu eksplisit'),
                  value: s.hideExplicit,
                  onChanged: (v) => n.update(s.copyWith(hideExplicit: v)),
                ),
                SwitchListTile(
                  title: const Text('Pantau rilis baru'),
                  value: s.releaseRadarEnabled,
                  onChanged: (v) =>
                      n.update(s.copyWith(releaseRadarEnabled: v)),
                ),
                SwitchListTile(
                  title: const Text('Buka tautan YouTube Music di sini'),
                  value: s.openYtMusicLinks,
                  onChanged: (v) => n.update(s.copyWith(openYtMusicLinks: v)),
                ),
              ],
            ),
          ],
        );

      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Data & Akun',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            Text(
              '${session.displayName} (${session.handle} · Role: ${session.roleLabel})',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (session.canAccessAdminPanel) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _apiCtrl,
                decoration: const InputDecoration(
                  labelText: 'URL Cloudflare Worker (Admin/Owner)',
                  hintText: 'https://sonara-api.namakamu.workers.dev',
                ),
                onSubmitted: (v) =>
                    n.update(s.copyWith(apiBaseUrl: v.trim())),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (session.canAccessAdminPanel)
                  FilledButton(
                    onPressed: () {
                      n.update(s.copyWith(apiBaseUrl: _apiCtrl.text.trim()));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('URL Worker disimpan.')),
                      );
                    },
                    child: const Text('Simpan URL'),
                  ),
                OutlinedButton.icon(
                  onPressed: _checkUpdates,
                  icon: const Icon(Icons.system_update_rounded, size: 17),
                  label: const Text('Cek Pembaruan'),
                ),
                FilledButton.tonal(
                  onPressed: _exportBackup,
                  child: const Text('Ekspor Cadangan (.JSON)'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(_updateStatus, style: Theme.of(context).textTheme.bodySmall),
          ],
        );
    }
  }
}
