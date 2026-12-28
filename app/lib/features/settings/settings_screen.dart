import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/services/local_storage_service.dart';
import '../../core/services/update_dialog.dart';
import '../../core/services/update_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_tokens.dart';
import '../desktop/desktop_settings_view.dart';
import '../study/study_provider.dart';
import 'auvalys_settings_widgets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  late final TextEditingController _apiCtrl;
  String _query = '';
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
    _searchCtrl.dispose();
    _apiCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkUpdates() async {
    setState(() => _updateStatus = 'Memeriksa rilis terbaru...');
    final info = await UpdateService.checkForUpdates(_apiCtrl.text.trim());
    if (!mounted) return;
    if (info == null) {
      setState(() => _updateStatus =
          'Offline / tidak dapat memeriksa rilis (v${UpdateService.currentVersion})');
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
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cadangan Lokal Sonara (.JSON)'),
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
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonStr));
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('JSON cadangan disalin.')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: const Text('Salin'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _openRestoreSheet() async {
    final pasteCtrl = TextEditingController();
    bool restoreSettings = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pulihkan dari Cadangan',
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Tempel isi file JSON cadangan Sonara untuk memulihkan pustaka, riwayat, dan pengaturan.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ikut pulihkan Pengaturan'),
                value: restoreSettings,
                onChanged: (v) => setModal(() => restoreSettings = v),
              ),
              TextField(
                controller: pasteCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: '{"sonara_settings_v2": ...}',
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    try {
                      final count =
                          await LocalStorageService.importAllBackupJson(
                        pasteCtrl.text.trim(),
                        includeSettings: restoreSettings,
                      );
                      await ref.read(sonaraSettingsProvider.notifier).reload();
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                      }
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                Text('Berhasil memulihkan $count entri data.'),
                          ),
                        );
                      }
                    } catch (_) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('Format JSON tidak valid.'),
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Pulihkan Sekarang'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _pushSubPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _openMusicSourceImportSheet({required bool isSpotify}) async {
    final ctrl = TextEditingController();
    final label = isSpotify ? 'Spotify' : 'YouTube Music';
    final hint = isSpotify
        ? 'https://open.spotify.com/playlist/...'
        : 'https://music.youtube.com/playlist?list=...';
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Impor & Sinkron $label'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isSpotify
                  ? 'Tempel tautan playlist, album, atau lagu publik Spotify (hingga 100 lagu per playlist publik).'
                  : 'Tempel tautan playlist atau lagu YouTube / YouTube Music untuk dimasukkan ke Pustaka.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Tautan $label',
                hintText: hint,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Impor Sekarang'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (raw == null || raw.isEmpty || !mounted) return;

    final audioNotifier = ref.read(audioEngineProvider.notifier);
    final res = isSpotify
        ? await audioNotifier.importSpotifyCollection(raw)
        : await audioNotifier.importYoutubeMusicCollection(raw);
    if (!mounted) return;

    if (res != null && res.tracks.isNotEmpty) {
      final s = ref.read(sonaraSettingsProvider);
      await ref.read(sonaraSettingsProvider.notifier).update(
            isSpotify
                ? s.copyWith(spotifyConnected: true)
                : s.copyWith(ytMusicConnected: true),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${res.tracks.length} lagu dari "${res.collectionTitle}" berhasil disinkronkan.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengimpor dari $label. Pastikan tautan valid dan bersifat publik.',
          ),
        ),
      );
    }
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
    final q = _query.trim().toLowerCase();

    final menuItems = <({
      IconData icon,
      String title,
      String value,
      String keywords,
      VoidCallback onTap,
    })>[
      (
        icon: Icons.play_circle_outline_rounded,
        title: 'Pemutaran',
        value: settings.audioQuality,
        keywords: 'pemutaran kualitas equalizer dac usb crossfade tidur suara',
        onTap: () => _pushSubPage(const _PlaybackSettingsPage()),
      ),
      (
        icon: Icons.lyrics_outlined,
        title: 'Lirik',
        value: settings.lyricsStyle == 'chat' ? 'Chat' : 'Baris',
        keywords: 'lirik duet samar terjemahan aksara latin chat baris',
        onTap: () => _pushSubPage(const _LyricsSettingsPage()),
      ),
      (
        icon: Icons.palette_outlined,
        title: 'Tampilan',
        value:
            '${brightnessLabel(settings.brightnessMode)} • ${settings.playerLayoutLabel}',
        keywords:
            'tampilan tema gelap terang amoled pemutar tegak klasik kartu kaca mini ambient',
        onTap: () => _pushSubPage(const _AppearanceSettingsPage()),
      ),
      (
        icon: Icons.donut_large_rounded,
        title: 'Dynamic Island dan widget',
        value: settings.dynamicIslandEnabled
            ? settings.dynamicIslandPreset
            : 'Mati',
        keywords:
            'dynamic island widget kapsul kartu siap pakai malam siang embun kristal senja',
        onTap: () => _pushSubPage(const _DynamicIslandSettingsPage()),
      ),
      (
        icon: Icons.speed_rounded,
        title: 'Performa',
        value: '${settings.activeEffectCount}/9 efek',
        keywords: 'performa lite mode hemat ram tes ponsel fps blur animasi',
        onTap: () => _pushSubPage(const _PerformanceSettingsPage()),
      ),
      (
        icon: Icons.map_outlined,
        title: 'Peta & RideCheck',
        value: settings.mapLayer == 'dark'
            ? 'Gelap'
            : settings.mapLayer == 'satellite'
                ? 'Satelit'
                : 'Standar',
        keywords: 'peta maps ridecheck suara navigasi layer satelit gelap',
        onTap: () => _pushSubPage(const _MapsSettingsPage()),
      ),
      (
        icon: Icons.tune_rounded,
        title: 'Umum',
        value: settings.appLanguage,
        keywords: 'umum bahasa negara eksplisit video rilis playlist tautan',
        onTap: () => _pushSubPage(const _GeneralSettingsPage()),
      ),
      (
        icon: Icons.storage_rounded,
        title: 'Data',
        value: 'Cache ${settings.songCacheLimitGb.toStringAsFixed(1)} GB',
        keywords: 'data penyimpanan cache unduhan cadangan backup json riwayat',
        onTap: () => _pushSubPage(
              _DataSettingsPage(
                onExport: _exportBackup,
                onRestore: _openRestoreSheet,
              ),
            ),
      ),
    ];

    final filtered = q.isEmpty
        ? menuItems
        : menuItems
            .where((m) =>
                m.title.toLowerCase().contains(q) ||
                m.keywords.contains(q) ||
                m.value.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          TextButton(
            onPressed: () async {
              await notifier.resetDefaults();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Pengaturan dikembalikan ke bawaan.')),
              );
            },
            child: const Text('Reset'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                AuvalysGroupCard(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: scheme.primary,
                          child: Text(
                            session.displayName.isNotEmpty
                                ? session.displayName[0].toUpperCase()
                                : 'S',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      session.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: alphaColor(scheme.primary, 0.16),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      session.roleLabel,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: scheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${session.handle} • Terakhir dicadangkan: ${settings.lastBackupAt}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: _exportBackup,
                            icon: const Icon(Icons.cloud_upload_outlined,
                                size: 18),
                            label: const Text('Cadangkan sekarang'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openRestoreSheet,
                            icon: const Icon(Icons.restore_rounded, size: 18),
                            label: const Text('Pulihkan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                AuvalysGroupCard(
                  children: List.generate(filtered.length, (i) {
                    final item = filtered[i];
                    return AuvalysNavRow(
                      icon: item.icon,
                      title: item.title,
                      valueText: item.value,
                      onTap: item.onTap,
                      showDivider: i != filtered.length - 1,
                    );
                  }),
                ),
                if (q.isEmpty || 'asal musik youtube spotify'.contains(q))
                  AuvalysGroupCard(
                    header: 'ASAL MUSIK',
                    children: [
                      ListTile(
                        leading: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: alphaColor(const Color(0xFFFF0033), 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.play_circle_fill_rounded,
                              color: Color(0xFFFF0033), size: 20),
                        ),
                        title: const Text('YouTube Music',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          ref.watch(audioEngineProvider).syncedYoutubeUrls.isNotEmpty
                              ? '${ref.watch(audioEngineProvider).syncedYoutubeUrls.length} playlist tersambung'
                              : 'Impor playlist atau lagu dari tautan YT Music',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing: FilledButton.tonal(
                          onPressed: () => _openMusicSourceImportSheet(
                            isSpotify: false,
                          ),
                          child: const Text('Impor / Sinkron'),
                        ),
                      ),
                      Divider(
                        height: 1,
                        indent: 62,
                        endIndent: 14,
                        color: alphaColor(Theme.of(context).dividerColor, 0.7),
                      ),
                      ListTile(
                        leading: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: alphaColor(const Color(0xFF1DB954), 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.graphic_eq_rounded,
                              color: Color(0xFF1DB954), size: 20),
                        ),
                        title: const Text('Spotify',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          ref.watch(audioEngineProvider).syncedSpotifyUrls.isNotEmpty
                              ? '${ref.watch(audioEngineProvider).syncedSpotifyUrls.length} playlist tersambung'
                              : 'Impor playlist, album, atau lagu publik',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing: OutlinedButton(
                          onPressed: () => _openMusicSourceImportSheet(
                            isSpotify: true,
                          ),
                          child: const Text('Impor / Sinkron'),
                        ),
                      ),
                    ],
                  ),
                if (session.canAccessAdminPanel && q.isEmpty)
                  AuvalysGroupCard(
                    header: 'SERVER & ADMIN',
                    padding: const EdgeInsets.all(14),
                    children: [
                      TextField(
                        controller: _apiCtrl,
                        decoration: const InputDecoration(
                          labelText: 'URL Cloudflare Worker API (Owner/Admin)',
                          hintText: 'https://sonara-api.workers.dev',
                        ),
                        onSubmitted: (v) => notifier
                            .update(settings.copyWith(apiBaseUrl: v.trim())),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.tonal(
                          onPressed: () {
                            notifier.update(settings.copyWith(
                                apiBaseUrl: _apiCtrl.text.trim()));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('URL API tersimpan.')),
                            );
                          },
                          child: const Text('Simpan URL API'),
                        ),
                      ),
                    ],
                  ),
                AuvalysGroupCard(
                  header: 'INFO SONARA',
                  children: [
                    AuvalysNavRow(
                      icon: Icons.system_update_alt_rounded,
                      title: 'Pembaruan Aplikasi',
                      subtitle: _updateStatus,
                      valueText: 'v${UpdateService.currentVersion}',
                      onTap: _checkUpdates,
                      showDivider: false,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Cari di pengaturan',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide:
                        BorderSide(color: Theme.of(context).dividerColor),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaybackSettingsPage extends ConsumerWidget {
  const _PlaybackSettingsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sonaraSettingsProvider);
    final n = ref.read(sonaraSettingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pemutaran')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          AuvalysGroupCard(
            header: 'KUALITAS',
            padding: const EdgeInsets.all(14),
            children: [
              Row(
                children: ['Hemat', 'Seimbang', 'Jernih', 'Hi-Fi'].map((q) {
                  final active = s.audioQuality == q;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => n.update(s.copyWith(audioQuality: q)),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: active
                                ? scheme.primary
                                : alphaColor(scheme.onSurface, 0.06),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                q == 'Hi-Fi'
                                    ? Icons.high_quality_rounded
                                    : Icons.graphic_eq_rounded,
                                size: 18,
                                color: active ? Colors.white : scheme.onSurface,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                q,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color:
                                      active ? Colors.white : scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Text(
                s.audioQuality == 'Hi-Fi'
                    ? 'Lossless / bitrate tertinggi di Wi-Fi dan data seluler'
                    : s.audioQuality == 'Jernih'
                        ? 'Tinggi di Wi-Fi dan data seluler'
                        : s.audioQuality == 'Seimbang'
                            ? 'Seimbang antara kejernihan dan kuota'
                            : 'Hemat kuota data seluler',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'SELAMA DIPUTAR',
            children: [
              AuvalysNavRow(
                title: 'Di antara lagu',
                valueText: s.betweenTracksMode == 'langsung'
                    ? 'Langsung'
                    : s.betweenTracksMode == 'automix'
                        ? 'AutoMix'
                        : 'Crossfade',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Di antara lagu',
                    subtitle: 'Atur transisi saat lagu berganti',
                    currentValue: s.betweenTracksMode,
                    options: const [
                      PickerOption(
                          value: 'langsung',
                          label: 'Langsung (Gapless)',
                          description: 'Tanpa jeda antar lagu'),
                      PickerOption(
                          value: 'crossfade_3',
                          label: 'Crossfade 3 detik',
                          description: 'Pudar halus 3 detik'),
                      PickerOption(
                          value: 'crossfade_6',
                          label: 'Crossfade 6 detik',
                          description: 'Pudar lembut 6 detik'),
                      PickerOption(
                          value: 'automix',
                          label: 'AutoMix',
                          description: 'Transisi otomatis selaras tempo'),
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
                title: 'Lagu yang sudah menunggu',
                valueText: s.queuedSongBehavior == 'pindahkan'
                    ? 'Pindahkan'
                    : 'Tambah lagi',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Lagu yang sudah menunggu',
                    currentValue: s.queuedSongBehavior,
                    options: const [
                      PickerOption(
                          value: 'pindahkan',
                          label: 'Pindahkan',
                          description:
                              'Pindahkan lagu yang sudah ada di antrean'),
                      PickerOption(
                          value: 'tambah_lagi',
                          label: 'Tambah lagi',
                          description: 'Izinkan duplikat di antrean'),
                    ],
                  );
                  if (res != null) {
                    n.update(s.copyWith(queuedSongBehavior: res));
                  }
                },
              ),
              AuvalysNavRow(
                title: 'Urutan acak',
                valueText: s.smartShuffle ? 'Acak pintar' : 'Acak biasa',
                showDivider: false,
                onTap: () async {
                  final res = await showAuvalysOptionSheet<bool>(
                    context,
                    title: 'Urutan acak',
                    currentValue: s.smartShuffle,
                    options: const [
                      PickerOption(
                          value: true,
                          label: 'Acak pintar',
                          description:
                              'Hindari artis yang sama berturut-turut'),
                      PickerOption(
                          value: false,
                          label: 'Acak biasa',
                          description: 'Acak murni tanpa filter'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(smartShuffle: res));
                },
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'SUARA KELUAR & EQUALIZER',
            children: [
              AuvalysNavRow(
                icon: Icons.usb_rounded,
                title: 'Sekarang lewat',
                subtitle: '${s.audioPrecision} • 48 kHz',
                valueText:
                    s.prioritizeUsbDac ? 'DAC USB / Speaker' : 'Speaker ponsel',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Presisi Audio Keluar',
                    currentValue: s.audioPrecision,
                    options: const [
                      PickerOption(
                          value: '16-bit', label: '16-bit (Standar CD)'),
                      PickerOption(value: '24-bit', label: '24-bit (Hi-Res)'),
                      PickerOption(
                          value: '32-bit', label: '32-bit Float (DAC)'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(audioPrecision: res));
                },
              ),
              AuvalysNavRow(
                icon: Icons.equalizer_rounded,
                title: 'Bentuk suara & Equalizer',
                subtitle:
                    'Mode ${s.eqMode.toUpperCase()} • Auto Preamp ${s.eqAutoPreamp ? "ON" : "OFF"}',
                valueText: s.eqPreset,
                onTap: () => _openEqSheet(context, ref),
              ),
              AuvalysNavRow(
                title: 'Kenyaringan lagu',
                valueText:
                    s.loudnessMode == 'asli' ? 'Asli tiap lagu' : 'Seragam',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Kenyaringan lagu',
                    currentValue: s.loudnessMode,
                    options: const [
                      PickerOption(
                          value: 'asli',
                          label: 'Asli tiap lagu',
                          description: 'Pertahankan dinamika asli mastering'),
                      PickerOption(
                          value: 'seragam',
                          label: 'Seragam (Normalisasi)',
                          description: 'Volume stabil antar semua lagu'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(loudnessMode: res));
                },
              ),
              SwitchListTile(
                title: const Text('Utamakan DAC USB',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: const Text('Dipakai begitu DAC tersambung'),
                value: s.prioritizeUsbDac,
                onChanged: (v) => n.update(s.copyWith(prioritizeUsbDac: v)),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'MUSIK MULAI & BERHENTI',
            children: [
              AuvalysNavRow(
                title: 'Saat aplikasi dibuka',
                valueText: s.onAppOpenAction == 'lanjutkan'
                    ? 'Lanjutkan antrean'
                    : 'Diam',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Saat aplikasi dibuka',
                    currentValue: s.onAppOpenAction,
                    options: const [
                      PickerOption(
                          value: 'lanjutkan', label: 'Lanjutkan antrean'),
                      PickerOption(
                          value: 'diam', label: 'Jangan putar otomatis'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(onAppOpenAction: res));
                },
              ),
              AuvalysNavRow(
                title: 'Saat Bluetooth tersambung',
                valueText: s.onBluetoothAction == 'tunggu' ? 'Tunggu' : 'Putar',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Saat Bluetooth tersambung',
                    currentValue: s.onBluetoothAction,
                    options: const [
                      PickerOption(value: 'tunggu', label: 'Tunggu'),
                      PickerOption(value: 'putar', label: 'Otomatis putar'),
                    ],
                  );
                  if (res != null) {
                    n.update(s.copyWith(onBluetoothAction: res));
                  }
                },
              ),
              AuvalysNavRow(
                title: 'Musik pagi',
                valueText: s.morningMusicTime,
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Musik pagi',
                    subtitle: 'Putar playlist favorit secara terjadwal di pagi hari',
                    currentValue: s.morningMusicTime,
                    options: const [
                      PickerOption(value: 'Belum ada', label: 'Belum ada'),
                      PickerOption(value: '05:30', label: '05:30'),
                      PickerOption(value: '06:00', label: '06:00'),
                      PickerOption(value: '06:30', label: '06:30'),
                      PickerOption(value: '07:00', label: '07:00'),
                    ],
                  );
                  if (res != null) {
                    n.update(s.copyWith(morningMusicTime: res));
                  }
                },
              ),
              AuvalysNavRow(
                title: 'Saat antrean habis',
                valueText: s.onQueueEndAction == 'sejenis'
                    ? 'Lanjut lagu sejenis'
                    : 'Berhenti',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Saat antrean habis',
                    currentValue: s.onQueueEndAction,
                    options: const [
                      PickerOption(
                          value: 'sejenis', label: 'Lanjut lagu sejenis'),
                      PickerOption(value: 'berhenti', label: 'Berhenti'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(onQueueEndAction: res));
                },
              ),
              AuvalysNavRow(
                title: 'Saat aplikasi lain bersuara',
                valueText: s.onOtherAudioAction == 'jeda'
                    ? 'Jeda'
                    : s.onOtherAudioAction == 'kecilkan'
                        ? 'Kecilkan'
                        : 'Tetap putar',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Saat aplikasi lain bersuara',
                    subtitle:
                        'Pilih Tetap putar agar musik tidak berhenti saat main game',
                    currentValue: s.onOtherAudioAction,
                    options: const [
                      PickerOption(value: 'jeda', label: 'Jeda sementara'),
                      PickerOption(value: 'kecilkan', label: 'Kecilkan volume'),
                      PickerOption(value: 'tetap', label: 'Tetap putar'),
                    ],
                  );
                  if (res != null) {
                    n.update(s.copyWith(onOtherAudioAction: res));
                  }
                },
              ),
              AuvalysNavRow(
                title: 'Jam tidur',
                valueText: s.sleepTimerMinutes == 0
                    ? 'Mati'
                    : '${s.sleepTimerMinutes} menit',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<int>(
                    context,
                    title: 'Jam tidur',
                    currentValue: s.sleepTimerMinutes,
                    options: const [
                      PickerOption(value: 0, label: 'Mati'),
                      PickerOption(value: 15, label: '15 menit'),
                      PickerOption(value: 30, label: '30 menit'),
                      PickerOption(value: 45, label: '45 menit'),
                      PickerOption(value: 60, label: '60 menit'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(sleepTimerMinutes: res));
                },
              ),
              SwitchListTile(
                title: const Text('Tetap putar saat aplikasi ditutup',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                value: s.keepPlayingWhenClosed,
                onChanged: (v) =>
                    n.update(s.copyWith(keepPlayingWhenClosed: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openEqSheet(BuildContext context, WidgetRef ref) async {
    const presets = [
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
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(sonaraSettingsProvider);
          final n = ref.read(sonaraSettingsProvider.notifier);
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Bentuk Suara & Equalizer',
                          style: Theme.of(ctx)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const Spacer(),
                      Switch(
                        value: s.eqEnabled,
                        onChanged: (v) => n.update(s.copyWith(eqEnabled: v)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  EqualizerCurvePreview(
                    preset: s.eqPreset,
                    preampDb: s.eqPreampDb,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'basic', label: Text('Basic')),
                      ButtonSegment(
                          value: 'pro', label: Text('Pro (Parametrik)')),
                    ],
                    selected: {s.eqMode},
                    onSelectionChanged: (v) =>
                        n.update(s.copyWith(eqMode: v.first)),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: presets
                        .map(
                          (p) => ChoiceChip(
                            label: Text(p),
                            selected: s.eqPreset == p,
                            onSelected: (_) =>
                                n.update(s.copyWith(eqPreset: p)),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Preamp Otomatis'),
                    value: s.eqAutoPreamp,
                    onChanged: (v) => n.update(s.copyWith(eqAutoPreamp: v)),
                  ),
                  Text('Preamp (${s.eqPreampDb.toStringAsFixed(1)} dB)',
                      style: Theme.of(ctx).textTheme.bodySmall),
                  Slider(
                    value: s.eqPreampDb.clamp(-6.0, 6.0),
                    min: -6,
                    max: 6,
                    divisions: 24,
                    onChanged: (v) => n.update(s.copyWith(eqPreampDb: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LyricsSettingsPage extends ConsumerWidget {
  const _LyricsSettingsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sonaraSettingsProvider);
    final n = ref.read(sonaraSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Lirik')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          LyricsLivePreviewCard(settings: s),
          AuvalysGroupCard(
            header: 'GAYA & SUSUNAN BARIS',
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
                  ButtonSegment(value: 'kiri', label: Text('Rata kiri')),
                  ButtonSegment(value: 'tengah', label: Text('Di tengah')),
                  ButtonSegment(value: 'kanan', label: Text('Rata kanan')),
                ],
                selected: {s.lyricsAlign},
                onSelectionChanged: (v) =>
                    n.update(s.copyWith(lyricsAlign: v.first)),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'rapat', label: Text('Rapat')),
                  ButtonSegment(value: 'sedang', label: Text('Sedang')),
                  ButtonSegment(value: 'lega', label: Text('Lega')),
                ],
                selected: {s.lyricsDensity},
                onSelectionChanged: (v) =>
                    n.update(s.copyWith(lyricsDensity: v.first)),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'SAAT LAGU BERJALAN',
            children: [
              SwitchListTile(
                title: const Text('Duet di dua sisi'),
                subtitle: const Text('Penyanyi kedua pindah ke kanan'),
                value: s.dualSideDuet,
                onChanged: (v) => n.update(s.copyWith(dualSideDuet: v)),
              ),
              SwitchListTile(
                title: const Text('Ikuti baris yang dinyanyikan'),
                subtitle:
                    const Text('Mati: lirik diam di tempat kamu menggulirnya'),
                value: s.lyricsFollowPlayback,
                onChanged: (v) => n.update(s.copyWith(lyricsFollowPlayback: v)),
              ),
              SwitchListTile(
                title: const Text('Baris lain dibuat samar'),
                value: s.dimOtherLines,
                onChanged: (v) => n.update(s.copyWith(dimOtherLines: v)),
              ),
              SwitchListTile(
                title: const Text('Titik saat jeda'),
                subtitle: const Text('Tampil di bagian tanpa vokal'),
                value: s.lyricsPauseDots,
                onChanged: (v) => n.update(s.copyWith(lyricsPauseDots: v)),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'SENTUHAN, LAYAR & BAHASA LAIN',
            children: [
              SwitchListTile(
                title: const Text('Ketuk baris untuk putar dari situ'),
                value: s.lyricsTapToSeek,
                onChanged: (v) => n.update(s.copyWith(lyricsTapToSeek: v)),
              ),
              SwitchListTile(
                title: const Text('Layar penuh tanpa bilah status'),
                value: s.lyricsFullscreenNoStatus,
                onChanged: (v) =>
                    n.update(s.copyWith(lyricsFullscreenNoStatus: v)),
              ),
              SwitchListTile(
                title: const Text('Kata di sampul'),
                subtitle: const Text('Baris sekarang tampil di bawah sampul'),
                value: s.lyricsOnCover,
                onChanged: (v) => n.update(s.copyWith(lyricsOnCover: v)),
              ),
              SwitchListTile(
                title: const Text('Lirik saat ponsel terkunci'),
                value: s.lyricsOnLockScreen,
                onChanged: (v) => n.update(s.copyWith(lyricsOnLockScreen: v)),
              ),
              AuvalysNavRow(
                icon: Icons.translate_rounded,
                title: 'Bahasa lain',
                subtitle: 'Aksara untuk huruf Latin & terjemahan',
                valueText: s.lyricsTranslationLang,
                showDivider: false,
                onTap: () => _openLyricsLanguageSheet(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openLyricsLanguageSheet(
      BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(sonaraSettingsProvider);
          final n = ref.read(sonaraSettingsProvider.notifier);
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bahasa Lain & Transliterasi',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Text('Huruf Latin (Korea / Jepang / Mandarin)',
                      style: Theme.of(ctx).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'mati', label: Text('Mati')),
                      ButtonSegment(value: 'di_bawah', label: Text('Di bawah')),
                      ButtonSegment(value: 'ganti', label: Text('Ganti')),
                    ],
                    selected: {s.lyricsRomanizationMode},
                    onSelectionChanged: (v) =>
                        n.update(s.copyWith(lyricsRomanizationMode: v.first)),
                  ),
                  const SizedBox(height: 14),
                  Text('Bahasa Terjemahan',
                      style: Theme.of(ctx).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: ['Indonesia', 'English', 'Jepang', 'Korea']
                        .map(
                          (lang) => ChoiceChip(
                            label: Text(lang),
                            selected: s.lyricsTranslationLang == lang,
                            onSelected: (_) => n.update(
                                s.copyWith(lyricsTranslationLang: lang)),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AppearanceSettingsPage extends ConsumerWidget {
  const _AppearanceSettingsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sonaraSettingsProvider);
    final n = ref.read(sonaraSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Tampilan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          AuvalysGroupCard(
            children: [
              AuvalysNavRow(
                icon: Icons.color_lens_outlined,
                title: 'Tema',
                subtitle:
                    '${brightnessLabel(s.brightnessMode)} • ${presetLabel(s.colorPreset)} • ${s.glassStyleMode == 'kaca' ? 'Kaca' : 'Padat'}',
                valueText: '${(s.fontScale * 100).round()}%',
                showDivider: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const _ThemeDetailPage()),
                ),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'SAAT MUSIK DIPUTAR (TAMPILAN PEMUTAR)',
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
                  const SizedBox(width: 8),
                  PlayerLayoutThumbnailCard(
                    layoutKey: 'klasik',
                    label: 'Klasik',
                    selected: s.playerLayout == 'klasik',
                    onTap: () => n.update(s.copyWith(playerLayout: 'klasik')),
                  ),
                  const SizedBox(width: 8),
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
              AuvalysNavRow(
                title: 'Latar kartu',
                valueText:
                    s.playerCardBg == 'sampul' ? 'Sampul' : 'Foto sendiri',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Latar kartu',
                    currentValue: s.playerCardBg,
                    options: const [
                      PickerOption(value: 'sampul', label: 'Sampul lagu'),
                      PickerOption(
                          value: 'foto_sendiri', label: 'Foto sendiri'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(playerCardBg: res));
                },
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                title: const Text('Gerak 3D'),
                value: s.player3dMotion,
                onChanged: (v) => n.update(s.copyWith(player3dMotion: v)),
              ),
              AuvalysNavRow(
                title: 'Sampul',
                valueText: s.playerCoverStyle,
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Bentuk Sampul Pemutar',
                    currentValue: s.playerCoverStyle,
                    options: const [
                      PickerOption(value: 'penuh', label: 'Penuh'),
                      PickerOption(value: 'kotak', label: 'Kotak'),
                      PickerOption(value: 'piringan', label: 'Piringan'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(playerCoverStyle: res));
                },
              ),
              AuvalysNavRow(
                title: 'Bilah putar',
                valueText: s.playerBarStyle,
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Gaya Bilah Putar',
                    currentValue: s.playerBarStyle,
                    options: const [
                      PickerOption(value: 'batang', label: 'Batang'),
                      PickerOption(value: 'gelombang', label: 'Gelombang'),
                      PickerOption(value: 'garis', label: 'Garis tipis'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(playerBarStyle: res));
                },
              ),
              AuvalysNavRow(
                title: 'Latar pemutar',
                valueText: s.playerBgStyle == 'kabut_sampul'
                    ? 'Kabut sampul'
                    : 'Warna polos',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Latar pemutar',
                    currentValue: s.playerBgStyle,
                    options: const [
                      PickerOption(
                          value: 'kabut_sampul',
                          label: 'Kabut sampul',
                          description: 'Warna sampul yang diburamkan'),
                      PickerOption(
                          value: 'warna_polos',
                          label: 'Warna polos',
                          description: 'Latar solid minim distraksi'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(playerBgStyle: res));
                },
              ),
              AuvalysNavRow(
                title: 'Gerak layar',
                valueText: s.screenMotionMode == 'ambient'
                    ? 'Mode ambient'
                    : s.screenMotionMode == 'layar_malam'
                        ? 'Layar malam'
                        : 'Statis',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Gerak layar (Mode Ambient)',
                    subtitle:
                        'Horizontal: kiri card song & kanan lirik; Vertikal: card song clean',
                    currentValue: s.screenMotionMode,
                    options: const [
                      PickerOption(value: 'ambient', label: 'Mode ambient'),
                      PickerOption(value: 'layar_malam', label: 'Layar malam'),
                      PickerOption(value: 'statis', label: 'Statis'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(screenMotionMode: res));
                },
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                title: const Text('Geser sampul untuk ganti lagu'),
                value: s.swipeCoverToChange,
                onChanged: (v) => n.update(s.copyWith(swipeCoverToChange: v)),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                title: const Text('Slider volume di pemutar'),
                value: s.showVolumeSliderInPlayer,
                onChanged: (v) =>
                    n.update(s.copyWith(showVolumeSliderInPlayer: v)),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                title: const Text('Tanda Reff di bilah putar'),
                value: s.showReffMarker,
                onChanged: (v) => n.update(s.copyWith(showReffMarker: v)),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                title: const Text('Klip sampul dari Spotify'),
                subtitle: const Text('Sambungkan Spotify dulu di Pengaturan'),
                value: s.spotifyCoverClips,
                onChanged: (v) => n.update(s.copyWith(spotifyCoverClips: v)),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                title: const Text('Layar tetap menyala'),
                subtitle: const Text('Selama pemutar terbuka'),
                value: s.keepScreenOnInPlayer,
                onChanged: (v) => n.update(s.copyWith(keepScreenOnInPlayer: v)),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'PEMUTAR MINI',
            padding: const EdgeInsets.all(14),
            children: [
              MiniPlayerMaterialPreview(material: s.miniPlayerMaterial),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  ('kaca', 'Kaca'),
                  ('polos', 'Polos'),
                  ('warna_lagu', 'Warna lagu'),
                  ('sampul', 'Sampul'),
                  ('malam', 'Malam'),
                ].map((item) {
                  final active = s.miniPlayerMaterial == item.$1;
                  return ChoiceChip(
                    label: Text(item.$2),
                    selected: active,
                    onSelected: (_) => n.update(s.copyWith(
                      miniPlayerMaterial: item.$1,
                      glassMiniPlayer: item.$1 == 'kaca',
                    )),
                  );
                }).toList(),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'SAAT MENJELAJAH & NAVIGASI',
            children: [
              AuvalysNavRow(
                title: 'Tab pembuka',
                subtitle: 'Halaman pertama saat Sonara dibuka',
                valueText: const [
                  'Home',
                  'Belajar',
                  'Peta',
                  'Pustaka',
                  'Profil',
                ][s.startupTabIndex.clamp(0, 4)],
                onTap: () async {
                  final res = await showAuvalysOptionSheet<int>(
                    context,
                    title: 'Pilih tab pembuka',
                    currentValue: s.startupTabIndex.clamp(0, 4),
                    options: const [
                      PickerOption(value: 0, label: 'Home'),
                      PickerOption(value: 1, label: 'Belajar'),
                      PickerOption(value: 2, label: 'Peta'),
                      PickerOption(value: 3, label: 'Pustaka'),
                      PickerOption(value: 4, label: 'Profil'),
                    ],
                  );
                  if (res != null) {
                    n.update(s.copyWith(startupTabIndex: res));
                  }
                },
              ),
              AuvalysNavRow(
                title: 'Nama tab',
                valueText: s.navTabLabelMode == 'semua'
                    ? 'Semua'
                    : s.navTabLabelMode == 'aktif'
                        ? 'Tab aktif'
                        : 'Tanpa nama',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Nama tab navigasi',
                    currentValue: s.navTabLabelMode,
                    options: const [
                      PickerOption(value: 'semua', label: 'Semua'),
                      PickerOption(value: 'aktif', label: 'Tab aktif saja'),
                      PickerOption(value: 'tanpa', label: 'Tanpa nama'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(navTabLabelMode: res));
                },
              ),
              AuvalysNavRow(
                title: 'Ukuran kisi',
                valueText: s.gridSize,
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Ukuran kisi daftar',
                    currentValue: s.gridSize,
                    options: const [
                      PickerOption(value: 'kecil', label: 'Kecil'),
                      PickerOption(value: 'sedang', label: 'Sedang'),
                      PickerOption(value: 'besar', label: 'Besar'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(gridSize: res));
                },
              ),
              SwitchListTile(
                title: const Text('Lipat saat menggulir'),
                subtitle: const Text('Bilah jadi bulatan kecil saat digulir'),
                value: s.collapseBarOnScroll,
                onChanged: (v) => n.update(s.copyWith(collapseBarOnScroll: v)),
              ),
              SwitchListTile(
                title: const Text('Lanjutkan dari tab terakhir'),
                value: s.resumeLastTab,
                onChanged: (v) => n.update(s.copyWith(resumeLastTab: v)),
              ),
              SwitchListTile(
                title: const Text('Geser lagu ke samping'),
                subtitle: const Text('Kanan: putar berikutnya. Kiri: antrean.'),
                value: s.swipeSongInList,
                onChanged: (v) => n.update(s.copyWith(swipeSongInList: v)),
              ),
              SwitchListTile(
                title: const Text('Gerak gaya iOS'),
                value: s.iosStyleMotion,
                onChanged: (v) => n.update(s.copyWith(iosStyleMotion: v)),
              ),
              SwitchListTile(
                title: const Text('Sampul video jadi kotak'),
                subtitle: const Text('Gambar video dipangkas rapi 1:1'),
                value: s.squareVideoThumb,
                onChanged: (v) => n.update(s.copyWith(squareVideoThumb: v)),
              ),
              AuvalysNavRow(
                title: 'Gaya ikon',
                subtitle: 'Gaya ikon di aplikasi dan layar utama',
                valueText: s.appIconStyle == 'garis'
                    ? 'Garis'
                    : (s.appIconStyle == 'tebal' ? 'Tebal' : 'Halus'),
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Gaya ikon aplikasi',
                    currentValue: s.appIconStyle,
                    options: const [
                      PickerOption(value: 'halus', label: 'Halus'),
                      PickerOption(value: 'garis', label: 'Garis'),
                      PickerOption(value: 'tebal', label: 'Tebal'),
                    ],
                  );
                  if (res != null) {
                    n.update(s.copyWith(appIconStyle: res));
                  }
                },
              ),
              SwitchListTile(
                title: const Text('Animasi streak'),
                value: s.streakAnimation,
                onChanged: (v) => n.update(s.copyWith(streakAnimation: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeDetailPage extends ConsumerWidget {
  const _ThemeDetailPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sonaraSettingsProvider);
    final n = ref.read(sonaraSettingsProvider.notifier);
    final p = SonaraPalette.resolve(
      preset: s.colorPreset,
      mode: s.brightnessMode,
      systemBrightness: MediaQuery.platformBrightnessOf(context),
    );
    const weightNames = ['Tipis', 'Biasa', 'Sedang', 'Tebal'];
    const weightValues = [
      FontWeight.w400,
      FontWeight.w500,
      FontWeight.w600,
      FontWeight.w700,
    ];
    final currentWeightIdx = s.boldText ? 3 : s.fontWeightIndex.clamp(0, 3);

    return Scaffold(
      appBar: AppBar(title: const Text('Tema')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          // Live Auvalys Theme Preview Card
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.border),
              gradient: s.coverGlow == SonaraCoverGlow.off
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        alphaColor(
                          p.accent,
                          s.coverGlow == SonaraCoverGlow.full ? 0.24 : 0.11,
                        ),
                        p.surface,
                      ],
                    ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sonara',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${brightnessLabel(s.brightnessMode)} • ${presetLabel(s.colorPreset)} • ${s.glassStyleMode == 'kaca' ? 'Kaca' : 'Padat'}',
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 12.5,
                          fontWeight: weightValues[currentWeightIdx],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: alphaColor(p.accent, 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${(s.fontScale * 100).round()}%',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          AuvalysGroupCard(
            header: 'TERANG DAN GELAP',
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
              Text('Gaya Kaca', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'kaca', label: Text('Kaca')),
                  ButtonSegment(value: 'padat', label: Text('Padat')),
                ],
                selected: {s.glassStyleMode},
                onSelectionChanged: (v) => n.update(s.copyWith(
                  glassStyleMode: v.first,
                  glassBlur: v.first == 'kaca',
                )),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'WARNA & CAHAYA SAMPUL',
            padding: const EdgeInsets.all(14),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SonaraColorPreset.values.map((preset) {
                  final swatch = presetSwatchColor(preset);
                  final selected = s.colorPreset == preset;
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
                    label: Text(presetLabel(preset)),
                    selected: selected,
                    onSelected: (_) =>
                        n.update(s.copyWith(colorPreset: preset)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ikuti sampul yang diputar'),
                value: s.dynamicCoverInMusic,
                onChanged: (v) => n.update(s.copyWith(dynamicCoverInMusic: v)),
              ),
              Text(
                'Cahaya sampul',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              SegmentedButton<SonaraCoverGlow>(
                segments: const [
                  ButtonSegment(
                    value: SonaraCoverGlow.off,
                    label: Text('Mati'),
                  ),
                  ButtonSegment(
                    value: SonaraCoverGlow.subtle,
                    label: Text('Tipis'),
                  ),
                  ButtonSegment(
                    value: SonaraCoverGlow.full,
                    label: Text('Penuh'),
                  ),
                ],
                selected: {s.coverGlow},
                onSelectionChanged: (v) =>
                    n.update(s.copyWith(coverGlow: v.first)),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'HURUF & UKURAN TAMPILAN',
            padding: const EdgeInsets.all(14),
            children: [
              AuvalysNavRow(
                title: 'Huruf',
                valueText: s.fontFamilyName,
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Pilih Huruf',
                    currentValue: s.fontFamilyName,
                    options: const [
                      PickerOption(value: 'Bawaan', label: 'Bawaan Sistem'),
                      PickerOption(
                        value: 'Plus Jakarta Sans',
                        label: 'Plus Jakarta Sans',
                      ),
                      PickerOption(value: 'Inter', label: 'Inter'),
                      PickerOption(value: 'Manrope', label: 'Manrope'),
                      PickerOption(value: 'Outfit', label: 'Outfit'),
                    ],
                  );
                  if (res != null) {
                    n.update(s.copyWith(fontFamilyName: res));
                  }
                },
              ),
              const SizedBox(height: 10),
              Text(
                'Bobot huruf • ${weightNames[currentWeightIdx]}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: List.generate(4, (i) {
                  final selected = currentWeightIdx == i;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == 3 ? 0 : 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => n.update(s.copyWith(
                          fontWeightIndex: i,
                          boldText: i == 3,
                        )),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? alphaColor(p.accent, 0.16)
                                : p.canvas,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected ? p.accent : p.border,
                              width: selected ? 1.4 : 0.9,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Aa',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: weightValues[i],
                                  color: selected ? p.accent : p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                weightNames[i],
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Teks tebal'),
                value: s.boldText,
                onChanged: (v) => n.update(s.copyWith(
                  boldText: v,
                  fontWeightIndex: v ? 3 : 1,
                )),
              ),
              Text(
                'Ukuran tampilan • Skala ${(s.fontScale * 100).round()}%',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: const [
                  (0.90, 'Kecil'),
                  (1.00, 'Normal'),
                  (1.10, 'Besar'),
                  (1.20, 'Lebih besar'),
                ].map((opt) {
                  final sel = (s.fontScale - opt.$1).abs() < 0.03;
                  return ChoiceChip(
                    label: Text(opt.$2),
                    selected: sel,
                    onSelected: (_) => n.update(s.copyWith(fontScale: opt.$1)),
                  );
                }).toList(),
              ),
              Slider(
                value: s.fontScale.clamp(0.85, 1.25),
                min: 0.85,
                max: 1.25,
                divisions: 8,
                onChanged: (v) => n.update(s.copyWith(fontScale: v)),
              ),
              const SizedBox(height: 6),
              OutlinedButton(
                onPressed: () => n.update(s.copyWith(
                  brightnessMode: SonaraBrightnessMode.auto,
                  colorPreset: SonaraColorPreset.warmPaper,
                  coverGlow: SonaraCoverGlow.subtle,
                  fontScale: 1.0,
                  fontWeightIndex: 1,
                  boldText: false,
                  fontFamilyName: 'Bawaan',
                  glassStyleMode: 'kaca',
                  glassBlur: true,
                )),
                child: const Text('Kembalikan tema bawaan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DynamicIslandSettingsPage extends ConsumerWidget {
  const _DynamicIslandSettingsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sonaraSettingsProvider);
    final n = ref.read(sonaraSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Dynamic Island dan widget')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          DynamicIslandLivePreview(settings: s),
          AuvalysGroupCard(
            children: [
              SwitchListTile(
                title: const Text('Dynamic Island',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Lagu tampil di atas aplikasi & Peta'),
                value: s.dynamicIslandEnabled,
                onChanged: (v) => n.update(s.copyWith(dynamicIslandEnabled: v)),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'GAYA & SIAP PAKAI',
            padding: const EdgeInsets.all(14),
            children: [
              Text('Siap pakai', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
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
              const SizedBox(height: 12),
              Text('Permukaan Kapsul',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  ('hitam', 'Hitam'),
                  ('putih', 'Putih'),
                  ('otomatis', 'Otomatis'),
                  ('buram', 'Buram'),
                  ('bening', 'Bening'),
                  ('sampul', 'Sampul'),
                  ('gradasi', 'Gradasi'),
                ].map((item) {
                  return ChoiceChip(
                    label: Text(item.$2),
                    selected: s.diSurfaceStyle == item.$1,
                    onSelected: (_) =>
                        n.update(s.copyWith(diSurfaceStyle: item.$1)),
                  );
                }).toList(),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'ATUR (KETUK UNTUK BUKA SUB-MENU)',
            children: [
              AuvalysNavRow(
                icon: Icons.light_mode_outlined,
                title: 'Warna dan cahaya',
                valueText: s.diRimLight
                    ? 'Pendar ${s.diGlowPercent.round()}%'
                    : 'Polos',
                onTap: () => _openDiColorSheet(context, ref),
              ),
              AuvalysNavRow(
                icon: Icons.crop_7_5_rounded,
                title: 'Kapsul',
                valueText: '${s.diCapsuleWidthDp.round()} dp • ${s.diEqShape}',
                onTap: () => _openDiCapsuleSheet(context, ref),
              ),
              AuvalysNavRow(
                icon: Icons.credit_card_rounded,
                title: 'Kartu',
                valueText: s.diCardLayout == 'kartu' ? 'Kartu' : 'Baris',
                onTap: () => _openDiCardSheet(context, ref),
              ),
              AuvalysNavRow(
                icon: Icons.album_outlined,
                title: 'Sampul',
                valueText: s.diCoverShape,
                onTap: () => _openDiCoverSheet(context, ref),
              ),
              AuvalysNavRow(
                icon: Icons.aspect_ratio_rounded,
                title: 'Letak dan ukuran',
                valueText:
                    s.diDockTop ? 'Tempel atas' : '${s.diOffsetY.round()} px',
                onTap: () => _openDiPositionSheet(context, ref),
              ),
              AuvalysNavRow(
                icon: Icons.touch_app_outlined,
                title: 'Sentuhan',
                valueText: s.diTapAction == 'buka_kartu'
                    ? 'Buka kartu'
                    : s.diTapAction == 'putar_jeda'
                        ? 'Putar / Jeda'
                        : 'Buka aplikasi',
                showDivider: false,
                onTap: () => _openDiTouchSheet(context, ref),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: () async {
              await n.resetDynamicIsland();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Dynamic Island dikembalikan ke awal.')),
              );
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Atur ulang Dynamic Island'),
          ),
        ],
      ),
    );
  }

  Future<void> _openDiColorSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(sonaraSettingsProvider);
          final n = ref.read(sonaraSettingsProvider.notifier);
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Warna dan cahaya',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  DynamicIslandLivePreview(settings: s),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Cahaya tepi (Rim Light)'),
                    value: s.diRimLight,
                    onChanged: (v) => n.update(s.copyWith(diRimLight: v)),
                  ),
                  Text('Warna Equalizer',
                      style: Theme.of(ctx).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'aksen', label: Text('Aksen')),
                      ButtonSegment(value: 'teks', label: Text('Ikut Teks')),
                    ],
                    selected: {s.diEqColorMode},
                    onSelectionChanged: (v) =>
                        n.update(s.copyWith(diEqColorMode: v.first)),
                  ),
                  const SizedBox(height: 12),
                  Text('Intensitas pendar (${s.diGlowPercent.round()}%)',
                      style: Theme.of(ctx).textTheme.bodySmall),
                  Slider(
                    value: s.diGlowPercent.clamp(0, 100),
                    min: 0,
                    max: 100,
                    onChanged: (v) => n.update(s.copyWith(diGlowPercent: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openDiCapsuleSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(sonaraSettingsProvider);
          final n = ref.read(sonaraSettingsProvider.notifier);
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pengaturan Kapsul',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  DynamicIslandLivePreview(settings: s),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Tampilkan Sampul'),
                    value: s.diShowCover,
                    onChanged: (v) => n.update(s.copyWith(diShowCover: v)),
                  ),
                  Text('Teks di Kapsul',
                      style: Theme.of(ctx).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'tanpa', label: Text('Tanpa')),
                      ButtonSegment(value: 'judul', label: Text('Judul')),
                      ButtonSegment(value: 'lirik', label: Text('Lirik')),
                    ],
                    selected: {s.diCapsuleTextMode},
                    onSelectionChanged: (v) =>
                        n.update(s.copyWith(diCapsuleTextMode: v.first)),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Tampilkan Equalizer'),
                    value: s.diShowEq,
                    onChanged: (v) => n.update(s.copyWith(diShowEq: v)),
                  ),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'batang', label: Text('Batang')),
                      ButtonSegment(
                          value: 'gelombang', label: Text('Gelombang')),
                      ButtonSegment(value: 'titik', label: Text('Titik')),
                    ],
                    selected: {s.diEqShape},
                    onSelectionChanged: (v) =>
                        n.update(s.copyWith(diEqShape: v.first)),
                  ),
                  const SizedBox(height: 12),
                  Text('Lebar Kapsul (${s.diCapsuleWidthDp.round()} dp)',
                      style: Theme.of(ctx).textTheme.bodySmall),
                  Slider(
                    value: s.diCapsuleWidthDp.clamp(180, 320),
                    min: 180,
                    max: 320,
                    onChanged: (v) => n.update(s.copyWith(diCapsuleWidthDp: v)),
                  ),
                  Text('Tinggi Kapsul (${s.diCapsuleHeightDp.round()} dp)',
                      style: Theme.of(ctx).textTheme.bodySmall),
                  Slider(
                    value: s.diCapsuleHeightDp.clamp(30, 48),
                    min: 30,
                    max: 48,
                    onChanged: (v) =>
                        n.update(s.copyWith(diCapsuleHeightDp: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openDiCardSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(sonaraSettingsProvider);
          final n = ref.read(sonaraSettingsProvider.notifier);
          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.86,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pengaturan Kartu',
                        style: Theme.of(ctx)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    DynamicIslandLivePreview(
                        settings: s, showExpandedCard: true),
                    Text('Susunan', style: Theme.of(ctx).textTheme.bodySmall),
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'kartu', label: Text('Kartu')),
                        ButtonSegment(value: 'baris', label: Text('Baris')),
                      ],
                      selected: {s.diCardLayout},
                      onSelectionChanged: (v) =>
                          n.update(s.copyWith(diCardLayout: v.first)),
                    ),
                    const SizedBox(height: 10),
                    Text('Sudut', style: Theme.of(ctx).textTheme.bodySmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: const [
                        ('ikut_kapsul', 'Ikut kapsul'),
                        ('kecil', 'Kecil'),
                        ('sedang', 'Sedang'),
                        ('besar', 'Besar'),
                      ].map((e) {
                        return ChoiceChip(
                          label: Text(e.$2),
                          selected: s.diCardRadiusMode == e.$1,
                          onSelected: (_) =>
                              n.update(s.copyWith(diCardRadiusMode: e.$1)),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Artis'),
                      value: s.diCardShowArtist,
                      onChanged: (v) =>
                          n.update(s.copyWith(diCardShowArtist: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Lirik'),
                      value: s.diCardShowLyrics,
                      onChanged: (v) =>
                          n.update(s.copyWith(diCardShowLyrics: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title:
                          const Text('Waktu lagu (Hanya pada susunan Kartu)'),
                      value: s.diCardShowTime,
                      onChanged: (v) => n.update(s.copyWith(diCardShowTime: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tombol putar'),
                      value: s.diCardShowPlayBtn,
                      onChanged: (v) =>
                          n.update(s.copyWith(diCardShowPlayBtn: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tombol suka'),
                      value: s.diCardShowLikeBtn,
                      onChanged: (v) =>
                          n.update(s.copyWith(diCardShowLikeBtn: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Slider volume'),
                      value: s.diCardShowVolume,
                      onChanged: (v) =>
                          n.update(s.copyWith(diCardShowVolume: v)),
                    ),
                    const SizedBox(height: 6),
                    Text('Ikon tombol',
                        style: Theme.of(ctx).textTheme.bodySmall),
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'isi', label: Text('Isi')),
                        ButtonSegment(value: 'garis', label: Text('Garis')),
                      ],
                      selected: {s.diCardIconStyle},
                      onSelectionChanged: (v) =>
                          n.update(s.copyWith(diCardIconStyle: v.first)),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openDiCoverSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(sonaraSettingsProvider);
          final n = ref.read(sonaraSettingsProvider.notifier);
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sampul Dynamic Island',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  DynamicIslandLivePreview(settings: s),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'kotak', label: Text('Kotak')),
                      ButtonSegment(value: 'bulat', label: Text('Bulat')),
                      ButtonSegment(value: 'piringan', label: Text('Piringan')),
                    ],
                    selected: {s.diCoverShape},
                    onSelectionChanged: (v) =>
                        n.update(s.copyWith(diCoverShape: v.first)),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Putar sampul saat lagu berjalan'),
                    value: s.diCoverSpin,
                    onChanged: (v) => n.update(s.copyWith(diCoverSpin: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openDiPositionSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(sonaraSettingsProvider);
          final n = ref.read(sonaraSettingsProvider.notifier);
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Letak dan ukuran',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Tempel di tepi atas'),
                    value: s.diDockTop,
                    onChanged: (v) => n.update(s.copyWith(diDockTop: v)),
                  ),
                  Text('Jarak dari tepi atas (${s.diOffsetY.round()} px)',
                      style: Theme.of(ctx).textTheme.bodySmall),
                  Slider(
                    value: s.diOffsetY.clamp(0, 24),
                    min: 0,
                    max: 24,
                    divisions: 12,
                    onChanged: (v) => n.update(s.copyWith(diOffsetY: v)),
                  ),
                  Text(
                    'Kelengkungan sudut (${s.diRadiusDp >= 22 ? 'Kapsul' : '${s.diRadiusDp.round()} dp'})',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  Slider(
                    value: s.diRadiusDp.clamp(4, 24),
                    min: 4,
                    max: 24,
                    divisions: 20,
                    onChanged: (v) => n.update(s.copyWith(diRadiusDp: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Tampil di mode landscape'),
                    value: s.diShowInLandscape,
                    onChanged: (v) =>
                        n.update(s.copyWith(diShowInLandscape: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openDiTouchSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final s = ref.watch(sonaraSettingsProvider);
          final n = ref.read(sonaraSettingsProvider.notifier);
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sentuhan Dynamic Island',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Text('Aksi saat kapsul diketuk',
                      style: Theme.of(ctx).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                          value: 'buka_kartu', label: Text('Buka kartu')),
                      ButtonSegment(
                          value: 'putar_jeda', label: Text('Putar/Jeda')),
                      ButtonSegment(value: 'buka_app', label: Text('Buka app')),
                    ],
                    selected: {s.diTapAction},
                    onSelectionChanged: (v) =>
                        n.update(s.copyWith(diTapAction: v.first)),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Geser kapsul untuk ganti lagu'),
                    value: s.diSwipeTrack,
                    onChanged: (v) => n.update(s.copyWith(diSwipeTrack: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Respons getar (Haptic)'),
                    value: s.diHapticOnTouch,
                    onChanged: (v) => n.update(s.copyWith(diHapticOnTouch: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PerformanceSettingsPage extends ConsumerWidget {
  const _PerformanceSettingsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sonaraSettingsProvider);
    final n = ref.read(sonaraSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Performa')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          PerformanceBarsCard(settings: s),
          AuvalysGroupCard(
            header: 'MODE PERFORMA',
            padding: const EdgeInsets.all(14),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(
                    onPressed: () => n.runDeviceBenchmark(),
                    child: const Text('Tes ponsel'),
                  ),
                  ChoiceChip(
                    label: const Text('Maksimal'),
                    selected: s.performanceMode == 'maksimal',
                    onSelected: (_) => n.applyMaxPerformance(),
                  ),
                  ChoiceChip(
                    label: const Text('Seimbang'),
                    selected: s.performanceMode == 'seimbang',
                    onSelected: (_) => n.applyBalancedPerformance(),
                  ),
                  ChoiceChip(
                    label: const Text('Hemat (Lite)'),
                    selected: s.performanceMode == 'hemat',
                    onSelected: (_) => n.applyLiteMode(),
                  ),
                ],
              ),
            ],
          ),
          AuvalysGroupCard(
            header:
                'RINCIAN (${[s.glassBlur, s.glassLens, s.lyricsLineBlur, s.animatedCover, s.smoothAnimations, s.highRefreshRate, s.highImageQuality, s.preloadScreens, s.exportVideoQuality == '1080p'].where((e) => e).length} DARI 9 EFEK AKTIF)',
            children: [
              SwitchListTile(
                title: const Text('Kaca buram'),
                value: s.glassBlur,
                onChanged: (v) => n.update(
                    s.copyWith(glassBlur: v, performanceMode: 'kustom')),
              ),
              SwitchListTile(
                title: const Text('Lensa kaca'),
                value: s.glassLens,
                onChanged: (v) => n.update(
                    s.copyWith(glassLens: v, performanceMode: 'kustom')),
              ),
              SwitchListTile(
                title: const Text('Blur baris lirik'),
                value: s.lyricsLineBlur,
                onChanged: (v) => n.update(
                    s.copyWith(lyricsLineBlur: v, performanceMode: 'kustom')),
              ),
              SwitchListTile(
                title: const Text('Sampul bergerak'),
                value: s.animatedCover,
                onChanged: (v) => n.update(
                    s.copyWith(animatedCover: v, performanceMode: 'kustom')),
              ),
              SwitchListTile(
                title: const Text('Animasi halus'),
                value: s.smoothAnimations,
                onChanged: (v) => n.update(
                    s.copyWith(smoothAnimations: v, performanceMode: 'kustom')),
              ),
              SwitchListTile(
                title: const Text('Refresh rate tinggi (120Hz)'),
                value: s.highRefreshRate,
                onChanged: (v) => n.update(
                    s.copyWith(highRefreshRate: v, performanceMode: 'kustom')),
              ),
              SwitchListTile(
                title: const Text('Kualitas gambar tinggi'),
                value: s.highImageQuality,
                onChanged: (v) => n.update(
                    s.copyWith(highImageQuality: v, performanceMode: 'kustom')),
              ),
              SwitchListTile(
                title: const Text('Muat layar lebih awal'),
                subtitle: const Text('Pemutar dan lirik terbuka lebih cepat'),
                value: s.preloadScreens,
                onChanged: (v) => n.update(
                    s.copyWith(preloadScreens: v, performanceMode: 'kustom')),
              ),
              AuvalysNavRow(
                title: 'Kualitas video yang dibagikan',
                valueText: s.exportVideoQuality,
                showDivider: false,
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Kualitas video yang dibagikan',
                    currentValue: s.exportVideoQuality,
                    options: const [
                      PickerOption(value: '1080p', label: '1080p (Full HD)'),
                      PickerOption(value: '720p', label: '720p (Hemat)'),
                    ],
                  );
                  if (res != null) {
                    n.update(s.copyWith(
                      exportVideoQuality: res,
                      performanceMode: 'kustom',
                    ));
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MapsSettingsPage extends ConsumerWidget {
  const _MapsSettingsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sonaraSettingsProvider);
    final n = ref.read(sonaraSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Peta & RideCheck')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          AuvalysGroupCard(
            header: 'TAMPILAN PETA & NAVIGASI',
            padding: const EdgeInsets.all(14),
            children: [
              Text('Gaya Layer Peta',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'dark', label: Text('Gelap')),
                  ButtonSegment(value: 'standard', label: Text('Standar')),
                  ButtonSegment(value: 'satellite', label: Text('Satelit')),
                ],
                selected: {s.mapLayer},
                onSelectionChanged: (v) =>
                    n.update(s.copyWith(mapLayer: v.first)),
              ),
              const SizedBox(height: 14),
              Text('Suara Navigasi Peta',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'on', label: Text('Aktif')),
                  ButtonSegment(value: 'alerts', label: Text('Peringatan')),
                  ButtonSegment(value: 'off', label: Text('Mati')),
                ],
                selected: {s.mapVoice},
                onSelectionChanged: (v) =>
                    n.update(s.copyWith(mapVoice: v.first)),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tampilkan info lalu lintas'),
                value: s.mapTraffic,
                onChanged: (v) => n.update(s.copyWith(mapTraffic: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto-Track perjalanan RideCheck'),
                value: s.rideAutoTrack,
                onChanged: (v) => n.update(s.copyWith(rideAutoTrack: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GeneralSettingsPage extends ConsumerWidget {
  const _GeneralSettingsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sonaraSettingsProvider);
    final n = ref.read(sonaraSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Umum')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          AuvalysGroupCard(
            header: 'BAHASA & WILAYAH',
            children: [
              AuvalysNavRow(
                icon: Icons.language_rounded,
                title: 'Bahasa menu',
                valueText: s.appLanguage,
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Bahasa menu',
                    currentValue: s.appLanguage,
                    options: const [
                      PickerOption(
                          value: 'Indonesia', label: 'Bahasa Indonesia'),
                      PickerOption(value: 'English', label: 'English'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(appLanguage: res));
                },
              ),
              SwitchListTile(
                title: const Text('Musik ikut negara ponsel'),
                subtitle: const Text('Judul dan saran dari YouTube Music'),
                value: s.musicFollowCountry,
                onChanged: (v) => n.update(s.copyWith(musicFollowCountry: v)),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'YANG TAMPIL & KABAR RILIS',
            children: [
              SwitchListTile(
                title: const Text('Sembunyikan lagu eksplisit'),
                value: s.hideExplicit,
                onChanged: (v) => n.update(s.copyWith(hideExplicit: v)),
              ),
              SwitchListTile(
                title: const Text('Video di daftar'),
                subtitle: const Text('Tampilkan hasil video musik langsung'),
                value: s.showVideoInList,
                onChanged: (v) => n.update(s.copyWith(showVideoInList: v)),
              ),
              SwitchListTile(
                title: const Text('Pantau rilis baru'),
                subtitle:
                    const Text('Dari artis yang kamu ikuti & sering putar'),
                value: s.releaseRadarEnabled,
                onChanged: (v) => n.update(s.copyWith(releaseRadarEnabled: v)),
              ),
              SwitchListTile(
                title: const Text('Beri tahu saat ada rilis baru'),
                value: s.releaseNotifyEnabled,
                onChanged: (v) => n.update(s.copyWith(releaseNotifyEnabled: v)),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'PLAYLIST & TAUTAN',
            children: [
              AuvalysNavRow(
                title: 'Letak lagu yang ditambahkan',
                valueText:
                    s.playlistAddPosition == 'atas' ? 'Di atas' : 'Di bawah',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Letak lagu yang ditambahkan',
                    currentValue: s.playlistAddPosition,
                    options: const [
                      PickerOption(value: 'atas', label: 'Di atas playlist'),
                      PickerOption(value: 'bawah', label: 'Di bawah playlist'),
                    ],
                  );
                  if (res != null) {
                    n.update(s.copyWith(playlistAddPosition: res));
                  }
                },
              ),
              SwitchListTile(
                title: const Text('Buka tautan YouTube Music di sini'),
                value: s.openYtMusicLinks,
                onChanged: (v) => n.update(s.copyWith(openYtMusicLinks: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DataSettingsPage extends ConsumerStatefulWidget {
  final VoidCallback onExport;
  final VoidCallback onRestore;

  const _DataSettingsPage({
    required this.onExport,
    required this.onRestore,
  });

  @override
  ConsumerState<_DataSettingsPage> createState() => _DataSettingsPageState();
}

class _DataSettingsPageState extends ConsumerState<_DataSettingsPage> {
  StorageBreakdown _storage = const StorageBreakdown();
  bool _loadingStorage = true;

  @override
  void initState() {
    super.initState();
    _refreshStorage();
  }

  Future<void> _refreshStorage() async {
    final b = await LocalStorageService.measureRealStorage();
    if (!mounted) return;
    setState(() {
      _storage = b;
      _loadingStorage = false;
    });
  }

  Future<void> _confirmAndClear({
    required String title,
    required String message,
    required Future<int> Function() action,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFA2D48),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final freed = await action();
    await _refreshStorage();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$title selesai (${LocalStorageService.formatBytes(freed)} dibebaskan).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sonaraSettingsProvider);
    final n = ref.read(sonaraSettingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final limitBytes = (s.songCacheLimitGb * 1024 * 1024 * 1024).round();
    final ratio = limitBytes > 0
        ? (_storage.audioCacheBytes / limitBytes).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Data')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          AuvalysGroupCard(
            header: 'PENYIMPANAN',
            padding: const EdgeInsets.all(14),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Terpakai di Perangkat',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    _loadingStorage
                        ? '...'
                        : LocalStorageService.formatBytes(_storage.totalBytes),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  backgroundColor: alphaColor(scheme.onSurface, 0.12),
                  valueColor: AlwaysStoppedAnimation(scheme.primary),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Unduhan: ${LocalStorageService.formatBytes(_storage.downloadsBytes)} · '
                'Cache lagu: ${LocalStorageService.formatBytes(_storage.audioCacheBytes)} · '
                'Gambar: ${LocalStorageService.formatBytes(_storage.imageCacheBytes)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Batas cache: ${s.songCacheLimitGb.toStringAsFixed(1)} GB · Cadangan terakhir: ${s.lastBackupAt}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'UNDUHAN & CACHE',
            children: [
              AuvalysNavRow(
                title: 'Kualitas unduhan',
                valueText: s.downloadQuality,
                onTap: () async {
                  final res = await showAuvalysOptionSheet<String>(
                    context,
                    title: 'Kualitas unduhan',
                    currentValue: s.downloadQuality,
                    options: const [
                      PickerOption(value: 'Sedang', label: 'Sedang'),
                      PickerOption(value: 'Tinggi', label: 'Tinggi'),
                      PickerOption(value: 'Hi-Fi', label: 'Hi-Fi'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(downloadQuality: res));
                },
              ),
              SwitchListTile(
                title: const Text('Unduh lagu yang disukai'),
                value: s.autoDownloadLiked,
                onChanged: (v) => n.update(s.copyWith(autoDownloadLiked: v)),
              ),
              SwitchListTile(
                title: const Text('Simpan lagu yang diputar ke cache'),
                value: s.cachePlayedSongs,
                onChanged: (v) => n.update(s.copyWith(cachePlayedSongs: v)),
              ),
              AuvalysNavRow(
                title: 'Batas cache lagu',
                valueText: '${s.songCacheLimitGb.toStringAsFixed(1)} GB',
                onTap: () async {
                  final res = await showAuvalysOptionSheet<double>(
                    context,
                    title: 'Batas cache lagu',
                    currentValue: s.songCacheLimitGb,
                    options: const [
                      PickerOption(value: 0.5, label: '500 MB'),
                      PickerOption(value: 1.0, label: '1,0 GB'),
                      PickerOption(value: 2.0, label: '2,0 GB'),
                      PickerOption(value: 4.0, label: '4,0 GB'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(songCacheLimitGb: res));
                },
              ),
              AuvalysNavRow(
                title: 'Batas cache gambar',
                valueText: '${s.imageCacheLimitMb} MB',
                showDivider: false,
                onTap: () async {
                  final res = await showAuvalysOptionSheet<int>(
                    context,
                    title: 'Batas cache gambar',
                    currentValue: s.imageCacheLimitMb,
                    options: const [
                      PickerOption(value: 200, label: '200 MB'),
                      PickerOption(value: 500, label: '500 MB'),
                      PickerOption(value: 1000, label: '1 GB'),
                    ],
                  );
                  if (res != null) n.update(s.copyWith(imageCacheLimitMb: res));
                },
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'KOSONGKAN',
            children: [
              ListTile(
                title: const Text(
                  'Hapus semua unduhan',
                  style: TextStyle(
                    color: Color(0xFFFA2D48),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: Text(
                  LocalStorageService.formatBytes(_storage.downloadsBytes),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => _confirmAndClear(
                  title: 'Hapus semua unduhan',
                  message:
                      'Seluruh file audio offline di folder unduhan Sonara akan dihapus dari perangkat.',
                  action: LocalStorageService.clearDownloads,
                ),
              ),
              ListTile(
                title: const Text(
                  'Kosongkan cache lagu',
                  style: TextStyle(
                    color: Color(0xFFFA2D48),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: Text(
                  LocalStorageService.formatBytes(_storage.audioCacheBytes),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => _confirmAndClear(
                  title: 'Kosongkan cache lagu',
                  message:
                      'Cache pemutaran sementara akan dibersihkan tanpa menghapus playlist dan favoritmu.',
                  action: LocalStorageService.clearAudioCache,
                ),
              ),
              ListTile(
                title: const Text(
                  'Kosongkan gambar',
                  style: TextStyle(
                    color: Color(0xFFFA2D48),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: Text(
                  LocalStorageService.formatBytes(_storage.imageCacheBytes),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => _confirmAndClear(
                  title: 'Kosongkan cache gambar',
                  message:
                      'Cache sampul album akan dihapus dan diunduh ulang otomatis saat dibutuhkan.',
                  action: LocalStorageService.clearImageCache,
                ),
              ),
            ],
          ),
          AuvalysGroupCard(
            header: 'CADANGAN & RIWAYAT',
            children: [
              AuvalysNavRow(
                icon: Icons.file_download_outlined,
                title: 'Simpan cadangan ke file',
                subtitle: 'Pustaka dan pengaturan dalam satu file JSON',
                onTap: widget.onExport,
              ),
              AuvalysNavRow(
                icon: Icons.file_upload_outlined,
                title: 'Pulihkan dari file',
                subtitle: 'Impor cadangan JSON Sonara',
                onTap: widget.onRestore,
              ),
              SwitchListTile(
                title: const Text('Simpan riwayat putar'),
                subtitle:
                    const Text('Jika mati, lagu tidak dicatat ke riwayat'),
                value: s.savePlayHistory,
                onChanged: (v) => n.update(s.copyWith(savePlayHistory: v)),
              ),
              SwitchListTile(
                title: const Text('Simpan pencarian'),
                value: s.saveSearchHistory,
                onChanged: (v) => n.update(s.copyWith(saveSearchHistory: v)),
              ),
              AuvalysNavRow(
                icon: Icons.playlist_add_rounded,
                title: 'Impor playlist',
                subtitle: 'Pulihkan atau masukkan playlist dari file JSON',
                onTap: widget.onRestore,
              ),
              AuvalysNavRow(
                icon: Icons.delete_sweep_outlined,
                title: 'Hapus riwayat putar...',
                subtitle: 'Bersihkan catatan lagu yang terakhir diputar',
                showDivider: false,
                onTap: () {
                  ref.read(audioEngineProvider.notifier).clearPlayHistory();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Riwayat putar lokal dibersihkan.'),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
