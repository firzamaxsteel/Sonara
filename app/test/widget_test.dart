import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonara/core/layout/responsive_shell.dart';
import 'package:sonara/core/services/audio_engine_service.dart';
import 'package:sonara/core/theme/settings_provider.dart';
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
    expect(find.byType(Sonara3dCoverStage), findsOneWidget);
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
    expect(find.byType(Sonara3dCoverStage), findsOneWidget);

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
    expect(find.byType(Sonara3dCoverStage), findsOneWidget);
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
}
