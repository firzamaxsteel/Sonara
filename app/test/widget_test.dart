import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonara/core/layout/responsive_shell.dart';
import 'package:sonara/features/auth/auth_screen.dart';

void main() {
  testWidgets('Sonara Mobile renders 6-tab navigation shell cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ResponsiveShell()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Beranda'), findsWidgets);
    expect(find.text('Belajar'), findsWidgets);
    expect(find.text('Cari'), findsWidgets);
    expect(find.text('Peta'), findsWidgets);
    expect(find.text('Pustaka'), findsWidgets);
    expect(find.text('Kamu'), findsWidgets);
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
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Buat Akun'), findsOneWidget);
  });
}
