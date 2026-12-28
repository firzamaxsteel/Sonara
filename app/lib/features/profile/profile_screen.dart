import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/services/admin_provider.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/services/streak_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../../core/theme/sonara_ui.dart';
import '../maps/map_ridecheck_provider.dart';
import '../settings/settings_screen.dart';
import '../studio/studio_screen.dart';
import '../study/study_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = SonaraColors.of(context);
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

    return SonaraPage(
      title: 'Profil',
      eyebrow: 'Akun & Aktivitas Sonara',
      glow: c.accent,
      actions: [
        SonaraCircleButton(
          icon: Icons.settings_rounded,
          tooltip: 'Pengaturan',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
          ),
        ),
      ],
      children: [
        const SizedBox(height: 14),

        // Editorial Account Header + Unified Metrics Bar
        SonaraGroup(
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        c.accent,
                        alphaColor(c.accent, 0.55),
                      ],
                    ),
                  ),
                  child: Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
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
                                color: c.ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: alphaColor(c.accent, 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              session.roleLabel,
                              style: TextStyle(
                                color: c.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        session.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SonaraType.rowSub(c.sub),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: c.hairline),
            const SizedBox(height: 14),

            // Flat 3-column metrics strip (no nested card borders)
            Row(
              children: [
                _metricColumn(
                  c,
                  value: '${streak.streakDays} hr',
                  label: 'Streak aktif',
                ),
                Container(width: 1, height: 32, color: c.hairline),
                _metricColumn(
                  c,
                  value: '$totalPlays×',
                  label: 'Lagu diputar',
                ),
                Container(width: 1, height: 32, color: c.hairline),
                _metricColumn(
                  c,
                  value: '${study.courses.length}',
                  label: 'Folder belajar',
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: c.hairline),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => ref.read(authProvider.notifier).logout(),
                icon: Icon(
                  auth.isGuest ? Icons.login_rounded : Icons.logout_rounded,
                  size: 17,
                ),
                label: Text(
                  auth.isGuest ? 'Masuk atau Daftar Akun' : 'Keluar dari Akun',
                ),
              ),
            ),
          ],
        ),

        // Studio & Social Features
        const SonaraSectionHeader(
          title: 'Studio & Ruang Dengar',
          caption: 'Fitur audio interaktif Sonara',
        ),
        Row(
          children: [
            Expanded(
              child: _studioFeatureCard(
                c: c,
                icon: Icons.tune_rounded,
                accent: const Color(0xFFD97706),
                title: 'Campur Lagu',
                subtitle: 'AutoMix & BPM Sync',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const MixLabSheet()),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _studioFeatureCard(
                c: c,
                icon: Icons.groups_rounded,
                accent: const Color(0xFF0D9488),
                title: 'Dengar Bersama',
                subtitle: 'Kode ruang & QR',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ListenTogetherSheet(),
                  ),
                ),
              ),
            ),
          ],
        ),

        // Linked Hubs & Support
        const SonaraSectionHeader(
          title: 'Lainnya di Sonara',
        ),
        SonaraGroup(
          children: [
            SonaraListRow(
              icon: Icons.two_wheeler_rounded,
              iconColor: const Color(0xFFEA580C),
              title: 'Garasi RideCheck',
              subtitle: mapState.vehicles.isEmpty
                  ? 'Belum ada kendaraan tercatat'
                  : '${mapState.vehicles.length} kendaraan · $totalOdoKm km tercatat',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
            ),
            SonaraListRow(
              icon: Icons.campaign_rounded,
              iconColor: const Color(0xFF2563EB),
              title: 'Info & Pengumuman',
              subtitle: adminState.announcements.isNotEmpty
                  ? adminState.announcements.first.title
                  : 'Belum ada kabar terbaru',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
            ),
            SonaraListRow(
              icon: Icons.flag_rounded,
              iconColor: const Color(0xFF64748B),
              title: 'Laporkan Masalah',
              subtitle: 'Kirim catatan bug atau masukan ke tim',
              divider: false,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _metricColumn(
    SonaraColors c, {
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: c.ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              fontFeatures: SonaraType.tabular,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: c.sub,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _studioFeatureCard({
    required SonaraColors c,
    required IconData icon,
    required Color accent,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return SonaraPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.hairline, width: 0.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: alphaColor(accent, 0.16),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SonaraType.rowTitle(c.ink),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: c.sub,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
