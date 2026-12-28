import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/services/admin_provider.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/services/streak_provider.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_tokens.dart';
import '../maps/map_ridecheck_provider.dart';
import '../settings/settings_screen.dart';
import '../studio/studio_screen.dart';
import '../study/study_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(sonaraSettingsProvider);
    final p = SonaraPalette.resolve(
      preset: settings.colorPreset,
      mode: settings.brightnessMode,
      systemBrightness: MediaQuery.platformBrightnessOf(context),
    );
    final study = ref.watch(studyProvider);
    final audio = ref.watch(audioEngineProvider);
    final streak = ref.watch(streakProvider);
    final mapState = ref.watch(mapRideCheckProvider);
    final adminState = ref.watch(adminProvider);
    final auth = ref.watch(authProvider);
    final session = auth.session;
    final initial = session.displayName.trim().isNotEmpty
        ? session.displayName.trim()[0].toUpperCase()
        : 'S';

    final totalPlays =
        audio.library.fold<int>(0, (sum, t) => sum + t.playCount);
    final totalOdoKm =
        mapState.vehicles.fold<int>(0, (sum, v) => sum + v.odometerKm);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            Row(
              children: [
                Text(
                  'Profil',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Pengaturan',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                  icon: Icon(Icons.settings_rounded, color: p.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Account Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: alphaColor(p.accent, 0.16),
                        child: Text(
                          initial,
                          style: TextStyle(
                            color: p.accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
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
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: alphaColor(p.accent, 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    session.roleLabel,
                                    style: TextStyle(
                                      color: p.accent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${session.email} · ${study.courses.length} folder belajar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => ref.read(authProvider.notifier).logout(),
                    icon: Icon(
                      auth.isGuest ? Icons.login_rounded : Icons.logout_rounded,
                      size: 16,
                    ),
                    label: Text(
                      auth.isGuest ? 'Masuk / Daftar Akun' : 'Keluar',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Real-time Activity Summary Card (tabular-nums)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ringkasan Aktivitas',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _statTile(
                        p,
                        value: '${streak.streakDays} hari',
                        label: 'Streak',
                      ),
                      const SizedBox(width: 8),
                      _statTile(
                        p,
                        value: '$totalPlaysx',
                        label: 'Diputar',
                      ),
                      const SizedBox(width: 8),
                      _statTile(
                        p,
                        value: '${study.courses.length} mapel',
                        label: 'Belajar',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Quick Actions
            Row(
              children: [
                Expanded(
                  child: _quickAction(
                    context,
                    p,
                    icon: Icons.tune_rounded,
                    label: 'Campur Lagu',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MixLabSheet()),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _quickAction(
                    context,
                    p,
                    icon: Icons.groups_rounded,
                    label: 'Dengar Bersama',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ListenTogetherSheet(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Grouped Links
            Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.border),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.two_wheeler_rounded, color: p.accent),
                      title: Text(
                        'Garasi RideCheck',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        mapState.vehicles.isEmpty
                            ? 'Belum ada kendaraan terdaftar'
                            : '${mapState.vehicles.length} kendaraan · $totalOdoKm km total',
                        style: TextStyle(
                          color: p.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: p.textSecondary,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                    Divider(height: 1, color: p.border),
                    ListTile(
                      leading: Icon(Icons.campaign_rounded, color: p.accent),
                      title: Text(
                        'Info & Pengumuman',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        adminState.announcements.isNotEmpty
                            ? adminState.announcements.first.title
                            : 'Belum ada pengumuman terbaru',
                        style: TextStyle(color: p.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: p.textSecondary,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                    Divider(height: 1, color: p.border),
                    ListTile(
                      leading: Icon(Icons.flag_rounded, color: p.accent),
                      title: Text(
                        'Laporkan masalah',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Kirim bug atau saran langsung ke Owner & Admin',
                        style: TextStyle(color: p.textSecondary),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: p.textSecondary,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statTile(
    SonaraPalette p, {
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: p.canvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(color: p.textSecondary, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickAction(
    BuildContext context,
    SonaraPalette p, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: p.accent, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
