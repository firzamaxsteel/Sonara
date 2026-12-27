import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'core/auth/auth_provider.dart';
import 'core/layout/responsive_shell.dart';
import 'core/theme/settings_provider.dart';
import 'core/theme/sonara_motion.dart';
import 'features/auth/auth_screen.dart';
import 'features/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    MediaKit.ensureInitialized();
  } catch (_) {
    // Allow running in test/headless environments without native libmpv.
  }
  runApp(const ProviderScope(child: SonaraApp()));
}

class SonaraApp extends ConsumerStatefulWidget {
  final bool skipSplash;

  const SonaraApp({super.key, this.skipSplash = false});

  @override
  ConsumerState<SonaraApp> createState() => _SonaraAppState();
}

class _SonaraAppState extends ConsumerState<SonaraApp> {
  late bool _showSplash;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.skipSplash;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sonaraSettingsProvider);
    final auth = ref.watch(authProvider);
    final systemBrightness = MediaQuery.platformBrightnessOf(context);
    final theme = buildSonaraTheme(settings, systemBrightness);

    return MaterialApp(
      title: 'Sonara',
      debugShowCheckedModeBanner: false,
      theme: theme,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(settings.fontScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: _showSplash
          ? SplashScreen(
              smoothAnimations: settings.smoothAnimations,
              onFinished: () {
                if (mounted) setState(() => _showSplash = false);
              },
            )
          : AnimatedSwitcher(
              duration: SonaraMotion.open,
              switchInCurve: SonaraMotion.smoothOut,
              child: auth.isAuthenticated
                  ? const ResponsiveShell(key: ValueKey('shell'))
                  : const AuthScreen(key: ValueKey('auth')),
            ),
    );
  }
}
