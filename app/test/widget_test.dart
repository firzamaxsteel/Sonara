import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonara/core/layout/dynamic_island_live.dart';
import 'package:sonara/core/layout/responsive_shell.dart';
import 'package:sonara/features/desktop/desktop_experience.dart';
import 'package:sonara/core/services/audio_engine_service.dart';
import 'package:sonara/core/services/update_dialog.dart';
import 'package:sonara/core/services/update_service.dart';
import 'package:sonara/core/theme/settings_provider.dart';
import 'package:sonara/core/theme/sonara_tokens.dart';
import 'package:sonara/features/auth/auth_screen.dart';
import 'package:sonara/features/music/now_playing_sheet.dart';
import 'package:sonara/features/music/player_3d_stage.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  testWidgets('Sonara Mobile renders 5-tab Liquid Glass navigation shell cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ResponsiveShell()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Belajar'), findsWidgets);
    expect(find.text('Peta'), findsWidgets);
    expect(find.text('Pustaka'), findsWidgets);
    expect(find.text('Profil'), findsWidgets);

    // Switch through tabs to verify zero layout overflow
    await tester.tap(find.text('Pustaka').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pustaka'), findsWidgets);

    await tester.tap(find.text('Profil').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Profil'), findsWidgets);
  });

  testWidgets('Sonara Desktop renders hover rail, playlists, and ambient clock',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ResponsiveShell()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Sonara'), findsWidgets);
    expect(find.byTooltip('Mode Jam Ambient'), findsOneWidget);

    await tester.tap(find.byTooltip('Mode Jam Ambient'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Keluar Mode Ambient'), findsOneWidget);
  });

  testWidgets('Sonara AuthScreen switches cleanly between Masuk and Daftar',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AuthScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Masuk'), findsWidgets);
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.text('Lanjutkan sebagai Tamu'), findsOneWidget);

    await tester.tap(find.text('Daftar'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Buat Akun'), findsOneWidget);
  });

  testWidgets('NowPlayingSheet renders all 3 modes with 3D spatial stage',
      (WidgetTester tester) async {
    addTearDown(tester.view.reset);

    // 1. Portrait Tegak
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: NowPlayingSheet()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Sonara3dPlayerBackdrop), findsOneWidget);
    expect(find.byType(Sonara3dCoverStage), findsAtLeastNWidgets(1));
    expect(find.byType(SonaraPlayerScrubber), findsOneWidget);

    // 2. Horizontal Klasik (2 columns)
    tester.view.physicalSize = const Size(844, 390);
    await container
        .read(sonaraSettingsProvider.notifier)
        .update(container.read(sonaraSettingsProvider).copyWith(
              playerLayout: 'klasik',
              playerCoverStyle: 'piringan',
              playerBarStyle: 'gelombang',
            ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Klasik'), findsWidgets);
    expect(find.byType(Sonara3dCoverStage), findsAtLeastNWidgets(1));

    // 3. Horizontal Kartu Kaca (3 columns spatial glass)
    await container
        .read(sonaraSettingsProvider.notifier)
        .update(container.read(sonaraSettingsProvider).copyWith(
              playerLayout: 'kartu_kaca',
              playerCoverStyle: 'penuh',
              playerBarStyle: 'garis',
            ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Kaca'), findsWidgets);
    expect(find.byType(Sonara3dCoverStage), findsAtLeastNWidgets(1));
    expect(find.byType(Sonara3dPlayerBackdrop), findsOneWidget);

    // 4. Switch live from Lagu -> MV inline 16:9 stage
    await tester.tap(find.text('MV').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(SonaraInlineMvStage), findsOneWidget);
  });

  test('parseSonaraLrc preserves milliseconds, duet tags, and word karaoke', () {
    const sampleLrc = '''
[00:12.45] <00:12.45>Hati-hati <00:13.20>di <00:13.65>jalan
[00:17.080] v2: Kukira kita akan bersama
''';
    final lines = parseSonaraLrc(sampleLrc);
    expect(lines.length, 2);
    expect(
      lines[0].timestamp,
      const Duration(seconds: 12, milliseconds: 450),
    );
    expect(lines[0].text, 'Hati-hati di jalan');
    expect(lines[0].words.length, 3);
    expect(
      lines[0].words[1].timestamp,
      const Duration(seconds: 13, milliseconds: 200),
    );
    expect(
      lines[1].timestamp,
      const Duration(seconds: 17, milliseconds: 80),
    );
    expect(lines[1].isSecondSinger, isTrue);
    expect(lines[1].text, 'Kukira kita akan bersama');
  });

  test('UpdateService cleans GitHub markdown & URLs from changelog', () {
    const raw = """
## What's Changed
* Tambah fitur update langsung di aplikasi by @firza in https://github.com/firzamaxsteel/Sonara/pull/12
- **Perbaikan bug** pada pengaturan
**Full Changelog**: https://github.com/firzamaxsteel/Sonara/compare/v1.2.8...v1.2.9
""";
    final lines = UpdateService.formatChangelogLines(raw);
    expect(lines.length, 2);
    expect(lines[0], 'Tambah fitur update langsung di aplikasi');
    expect(lines[1], 'Perbaikan bug pada pengaturan');
  });

  testWidgets('SonaraUpdateCardDialog shows logo, name, version, changelog, and Update button',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const info = AppReleaseInfo(
      version: '1.3.0',
      changelog: '- Update langsung di aplikasi\n- Kartu update lebih rapi',
      downloadUrl: 'https://example.com/sonara.apk',
      hasUpdate: true,
    );

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Center(child: SonaraUpdateCardDialog(info: info)),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Sonara'), findsOneWidget);
    expect(find.text('v1.3.0'), findsOneWidget);
    expect(find.text('Update langsung di aplikasi'), findsOneWidget);
    expect(find.text('Kartu update lebih rapi'), findsOneWidget);
    expect(find.text('Update Sekarang'), findsOneWidget);
    expect(find.text('Nanti'), findsOneWidget);
  });

  test('All 10 Auvalys-style SonaraColorPreset themes resolve across Light, Dark, and AMOLED', () {
    expect(SonaraColorPreset.values.length, 10);
    for (final preset in SonaraColorPreset.values) {
      expect(presetLabel(preset).isNotEmpty, isTrue);
      expect(presetSwatchColor(preset), isNot(Colors.transparent));
      for (final mode in SonaraBrightnessMode.values) {
        final pal = SonaraPalette.resolve(
          preset: preset,
          mode: mode,
          systemBrightness: Brightness.dark,
        );
        expect(pal.accent, isNot(Colors.transparent));
      }
    }
  });

  testWidgets('SonaraDynamicIslandLive expands from capsule to interactive card',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SonaraDynamicIslandLive(onOpenPlayer: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(SonaraDynamicIslandLive), findsOneWidget);
    // Tap capsule to expand into full interactive Card
    await tester.tap(find.byType(SonaraDynamicIslandLive));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byTooltip('Lipat kapsul'), findsOneWidget);
  });

  testWidgets('DesktopNowPlayingOverlay switches across Tegak, Klasik, and Kartu Kaca',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: DesktopNowPlayingOverlay(
            onClose: () {},
            onOpenAmbientClock: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Tegak'), findsOneWidget);
    expect(find.text('Klasik'), findsOneWidget);
    expect(find.text('Kartu Kaca'), findsOneWidget);

    await tester.tap(find.text('Klasik'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Sonara3dCoverStage), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Kartu Kaca'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SonaraPlayerScrubber), findsOneWidget);
  });

  test('normalizeSonaraMetadata formats artist & title like YT Music / Spotify / Apple Music', () {
    final a = normalizeSonaraMetadata(
      'Tulus - Hati-Hati di Jalan (Official Music Video) [4K]',
      'Tulus Official',
    );
    expect(a.artist, 'Tulus');
    expect(a.title, 'Hati-Hati di Jalan');

    final b = normalizeSonaraMetadata(
      'Die With A Smile (ft. Bruno Mars) [Official Audio]',
      'Lady Gaga - Topic',
    );
    expect(b.artist, 'Lady Gaga');
    expect(b.title, 'Die With A Smile (feat. Bruno Mars)');
  });
}
