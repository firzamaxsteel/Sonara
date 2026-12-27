import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import '../splash/splash_screen.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _isRegister = false;
  bool _obscurePassword = true;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final notifier = ref.read(authProvider.notifier);
    if (_isRegister) {
      await notifier.register(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        password: _passCtrl.text,
      );
    } else {
      await notifier.login(
        email: _emailCtrl.text,
        password: _passCtrl.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final settings = ref.watch(sonaraSettingsProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCloud = settings.apiBaseUrl.trim().isNotEmpty;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Atmospheric radial backdrop matching Sonara brand glow
          DecoratedBox(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0C0D11) : const Color(0xFFF5F3EE),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.0, -0.55),
                  radius: 1.05,
                  colors: [
                    alphaColor(scheme.primary, isDark ? 0.24 : 0.14),
                    alphaColor(scheme.primary, 0.0),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: settings.glassBlur ? 24 : 0,
                        sigmaY: settings.glassBlur ? 24 : 0,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: isDark
                              ? alphaColor(const Color(0xFF151720), 0.78)
                              : alphaColor(Colors.white, 0.88),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: isDark
                                ? alphaColor(Colors.white, 0.12)
                                : alphaColor(Colors.black, 0.08),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: alphaColor(
                                  Colors.black, isDark ? 0.42 : 0.10),
                              blurRadius: 32,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(
                              child: SonaraLogoMark(size: 62, showSquircle: true),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Sonara',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.6,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isCloud
                                  ? 'Masuk untuk sinkronisasi musik, belajar, dan peta'
                                  : 'Akun pertama di perangkat ini otomatis menjadi Owner',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 20),

                            // Segmented Masuk | Daftar toggle
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? alphaColor(Colors.white, 0.06)
                                    : alphaColor(Colors.black, 0.05),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _AuthTabBtn(
                                      label: 'Masuk',
                                      active: !_isRegister,
                                      accent: scheme.primary,
                                      onTap: () =>
                                          setState(() => _isRegister = false),
                                    ),
                                  ),
                                  Expanded(
                                    child: _AuthTabBtn(
                                      label: 'Daftar',
                                      active: _isRegister,
                                      accent: scheme.primary,
                                      onTap: () =>
                                          setState(() => _isRegister = true),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            AnimatedSize(
                              duration: SonaraMotion.open,
                              curve: SonaraMotion.smoothOut,
                              child: Column(
                                children: [
                                  if (_isRegister) ...[
                                    TextField(
                                      controller: _nameCtrl,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        labelText: 'Nama lengkap',
                                        prefixIcon: Icon(Icons.person_outline_rounded),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  TextField(
                                    controller: _emailCtrl,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Email',
                                      prefixIcon: Icon(Icons.email_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _passCtrl,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _submit(),
                                    decoration: InputDecoration(
                                      labelText: 'Kata sandi',
                                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Tampilkan sandi'
                                            : 'Sembunyikan sandi',
                                        onPressed: () => setState(
                                            () => _obscurePassword = !_obscurePassword),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            if (auth.error != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: alphaColor(scheme.error, 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: alphaColor(scheme.error, 0.45),
                                  ),
                                ),
                                child: Text(
                                  auth.error!,
                                  style: TextStyle(
                                    color: scheme.error,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),

                            SonaraPressable(
                              onTap: auth.isLoading ? null : _submit,
                              hoverScale: 1.01,
                              pressScale: 0.975,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: auth.isLoading ? null : _submit,
                                child: auth.isLoading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        _isRegister ? 'Buat Akun' : 'Masuk',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: auth.isLoading
                                  ? null
                                  : () => ref
                                      .read(authProvider.notifier)
                                      .continueAsGuest(),
                              child: const Text('Lanjutkan sebagai Tamu'),
                            ),
                          ],
                        ),
                      ),
                    ),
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

class _AuthTabBtn extends StatelessWidget {
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _AuthTabBtn({
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: SonaraMotion.hover,
        curve: SonaraMotion.smoothOut,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: active
                ? Colors.white
                : alphaColor(Theme.of(context).colorScheme.onSurface, 0.7),
          ),
        ),
      ),
    );
  }
}
