import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/local_storage_service.dart';
import '../../core/services/update_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_tokens.dart';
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
    (icon: Icons.palette_rounded, label: 'Tampilan'),
    (icon: Icons.home_rounded, label: 'Beranda & Lirik'),
    (icon: Icons.graphic_eq_rounded, label: 'Pemutaran & Suara'),
    (icon: Icons.donut_large_rounded, label: 'Dynamic Island'),
    (icon: Icons.map_rounded, label: 'Peta & RideCheck'),
    (icon: Icons.speed_rounded, label: 'Performa'),
    (icon: Icons.cloud_done_rounded, label: 'Akun & Cloud'),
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
    if (info.hasUpdate && info.downloadUrl.isNotEmpty) {
      await UpdateService.openDownloadUrl(info.downloadUrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sonaraSettingsProvider);
    final notifier = ref.read(sonaraSettingsProvider.notifier);
    final session = ref.watch(authSessionProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
          // Left Column: Category Navigation (matches video 00:44-00:50)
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

          // Right Column: Active Category Panel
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
                  isDark,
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
    SonaraSettings settings,
    SonaraSettingsNotifier notifier,
    dynamic session,
    ColorScheme scheme,
    bool isDark,
  ) {
    switch (_selectedCategory) {
      case 0: // Tampilan
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tampilan',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontSize: 30, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 18),
            const Text('Tema', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final item in const [
                  (
                    mode: SonaraBrightnessMode.dark,
                    label: 'Gelap',
                    bg: Color(0xFF14161D),
                    card: Color(0xFF232631),
                    fg: Colors.white
                  ),
                  (
                    mode: SonaraBrightnessMode.light,
                    label: 'Terang',
                    bg: Color(0xFFF6F2EA),
                    card: Color(0xFFFFFFFF),
                    fg: Color(0xFF1C2B5A)
                  ),
                  (
                    mode: SonaraBrightnessMode.auto,
                    label: 'Ikuti Windows',
                    bg: Color(0xFF252A38),
                    card: Color(0xFF394156),
                    fg: Colors.white
                  ),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => notifier.update(
                          settings.copyWith(brightnessMode: item.mode),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: item.bg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: settings.brightnessMode == item.mode
                                  ? scheme.primary
                                  : Theme.of(context).dividerColor,
                              width:
                                  settings.brightnessMode == item.mode ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 68,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: item.card,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 14,
                                      decoration: BoxDecoration(
                                        color: alphaColor(item.fg, 0.16),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            height: 8,
                                            width: 54,
                                            decoration: BoxDecoration(
                                              color: alphaColor(item.fg, 0.7),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Container(
                                            height: 6,
                                            width: 82,
                                            decoration: BoxDecoration(
                                              color: alphaColor(item.fg, 0.25),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Center(
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    color: item.fg,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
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
            const SizedBox(height: 22),
            const Text('Warna aksen',
                style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              children: [
                for (final preset in const [
                  (p: SonaraColorPreset.warmPaper, color: Color(0xFFFF7A1A)),
                  (p: SonaraColorPreset.calmTide, color: Color(0xFF169E74)),
                  (p: SonaraColorPreset.freshMint, color: Color(0xFFD97A00)),
                  (p: SonaraColorPreset.neutral, color: Color(0xFF64748B)),
                ])
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => notifier.update(
                      settings.copyWith(colorPreset: preset.p),
                    ),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: preset.color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: settings.colorPreset == preset.p
                              ? Colors.white
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Liquid glass'),
              subtitle: const Text(
                  'Panel kaca buram melayang pada sidebar dan bar pemutar'),
              value: settings.glassBlur,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(glassBlur: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Warna jendela ikut sampul'),
              subtitle: const Text(
                  'Latar belakang full-bleed menyesuaikan warna sampul lagu aktif'),
              value: settings.dynamicCoverInMusic,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(dynamicCoverInMusic: v)),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ukuran tampilan',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      Text('Skala teks seluruh antarmuka Desktop',
                          style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final s in const [
                      (label: 'Kecil', val: 0.92),
                      (label: 'Normal', val: 1.0),
                      (label: 'Besar', val: 1.08),
                      (label: 'Lebih besar', val: 1.16),
                    ])
                      ChoiceChip(
                        label: Text(s.label),
                        selected: (settings.fontScale - s.val).abs() < 0.03,
                        onSelected: (_) => notifier.update(
                          settings.copyWith(fontScale: s.val),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        );

      case 1: // Beranda & Lirik
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Beranda & Lirik',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Jam Ambient di layar Desktop'),
              value: settings.deskAmbientClock,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(deskAmbientClock: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Redupkan baris lirik lain'),
              value: settings.dimOtherLines,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(dimOtherLines: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan duet kiri & kanan'),
              value: settings.dualSideDuet,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(dualSideDuet: v)),
            ),
          ],
        );

      case 2: // Pemutaran & Suara
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pemutaran & Suara',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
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
              title: const Text('Simpan riwayat pemutaran'),
              value: settings.savePlayHistory,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(savePlayHistory: v)),
            ),
          ],
        );

      case 3: // Dynamic Island
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dynamic Island',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Aktifkan Dynamic Island di Peta'),
              value: settings.dynamicIslandEnabled,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(dynamicIslandEnabled: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Cahaya tepi (Rim light)'),
              value: settings.diRimLight,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(diRimLight: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan sampul & equalizer mini'),
              value: settings.diShowCover,
              onChanged: (v) => notifier.update(
                settings.copyWith(diShowCover: v, diShowEq: v),
              ),
            ),
          ],
        );

      case 4: // Peta & RideCheck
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
              children: [
                for (final l in const [
                  ('dark', 'Gelap'),
                  ('standard', 'Standar'),
                  ('satellite', 'Satelit'),
                ])
                  ChoiceChip(
                    label: Text(l.$2),
                    selected: settings.mapLayer == l.$1,
                    onSelected: (_) =>
                        notifier.update(settings.copyWith(mapLayer: l.$1)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Rekam RideCheck otomatis'),
              value: settings.rideAutoTrack,
              onChanged: (v) =>
                  notifier.update(settings.copyWith(rideAutoTrack: v)),
            ),
          ],
        );

      case 5: // Performa
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Performa',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            Text('Status uji: ${settings.lastBenchmarkResult}'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              children: [
                FilledButton(
                  onPressed: notifier.applyMaxPerformance,
                  child: const Text('Mode Maksimal'),
                ),
                OutlinedButton(
                  onPressed: notifier.applyLiteMode,
                  child: const Text('Mode Hemat'),
                ),
                OutlinedButton(
                  onPressed: notifier.runDeviceBenchmark,
                  child: const Text('Uji Perangkat'),
                ),
              ],
            ),
          ],
        );

      default: // Akun & Cloud
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Akun & Cloud',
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
                    notifier.update(settings.copyWith(apiBaseUrl: v.trim())),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              children: [
                if (session.canAccessAdminPanel)
                  FilledButton(
                    onPressed: () {
                      notifier.update(
                        settings.copyWith(apiBaseUrl: _apiCtrl.text.trim()),
                      );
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
                OutlinedButton(
                  onPressed: () async {
                    final backup =
                        await LocalStorageService.exportAllBackupJson();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Cadangan siap (${backup.length} karakter JSON).'),
                      ),
                    );
                  },
                  child: const Text('Ekspor Cadangan'),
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
