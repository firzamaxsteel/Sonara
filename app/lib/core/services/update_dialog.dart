import 'dart:io' show Platform;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/settings_provider.dart';
import '../theme/sonara_tokens.dart';
import 'update_service.dart';

Future<void> showSonaraUpdateDialog(
  BuildContext context,
  AppReleaseInfo info,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !info.isMandatory,
    builder: (_) => SonaraUpdateCardDialog(info: info),
  );
}

enum _UpdatePhase {
  idle,
  downloading,
  permissionRequired,
  installing,
  desktopReady,
  error,
}

class SonaraUpdateCardDialog extends ConsumerStatefulWidget {
  final AppReleaseInfo info;

  const SonaraUpdateCardDialog({super.key, required this.info});

  @override
  ConsumerState<SonaraUpdateCardDialog> createState() =>
      _SonaraUpdateCardDialogState();
}

class _SonaraUpdateCardDialogState
    extends ConsumerState<SonaraUpdateCardDialog> {
  _UpdatePhase _phase = _UpdatePhase.idle;
  double? _progress;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedPath;
  String? _statusMessage;
  CancelToken? _cancelToken;

  bool get _isDownloading => _phase == _UpdatePhase.downloading;

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<void> _startOrRetryUpdate() async {
    if (_phase == _UpdatePhase.permissionRequired && _downloadedPath != null) {
      await _triggerInstall(_downloadedPath!);
      return;
    }

    if (_phase == _UpdatePhase.desktopReady && _downloadedPath != null) {
      await UpdateService.installDownloadedFile(_downloadedPath!);
      return;
    }

    if (kIsWeb || (!Platform.isAndroid && !Platform.isWindows && !Platform.isMacOS && !Platform.isIOS)) {
      setState(() {
        _phase = _UpdatePhase.error;
        _statusMessage =
            'Pembaruan langsung belum didukung di sistem operasi ini.';
      });
      return;
    }

    if (widget.info.downloadUrl.trim().isEmpty) {
      setState(() {
        _phase = _UpdatePhase.error;
        _statusMessage = 'File pembaruan untuk perangkat ini belum tersedia.';
      });
      return;
    }

    final token = CancelToken();
    setState(() {
      _cancelToken = token;
      _phase = _UpdatePhase.downloading;
      _progress = 0;
      _receivedBytes = 0;
      _totalBytes = 0;
      _statusMessage = null;
    });

    try {
      final path = await UpdateService.downloadUpdate(
        widget.info,
        cancelToken: token,
        onProgress: (ratio, received, total) {
          if (!mounted) {
            return;
          }
          setState(() {
            _progress = ratio;
            _receivedBytes = received;
            _totalBytes = total;
          });
        },
      );
      if (!mounted) {
        return;
      }
      _downloadedPath = path;
      await _triggerInstall(path);
    } on DioException catch (e) {
      if (!mounted) {
        return;
      }
      if (e.type == DioExceptionType.cancel) {
        setState(() {
          _phase = _UpdatePhase.idle;
          _progress = null;
          _statusMessage = null;
        });
        return;
      }
      setState(() {
        _phase = _UpdatePhase.error;
        _statusMessage = 'Unduhan terputus. Periksa koneksi lalu coba lagi.';
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _phase = _UpdatePhase.error;
        _statusMessage = e is StateError
            ? e.message
            : 'Gagal mengunduh pembaruan. Coba lagi nanti.';
      });
    } finally {
      _cancelToken = null;
    }
  }

  Future<void> _triggerInstall(String path) async {
    setState(() {
      _phase = _UpdatePhase.installing;
      _statusMessage = 'Membuka pemasang...';
    });

    final result = await UpdateService.installDownloadedFile(path, sourceDownloadUrl: widget.info.downloadUrl);
    if (!mounted) {
      return;
    }

    switch (result) {
      case InstallLaunchResult.restartingApp:
        setState(() {
          _phase = _UpdatePhase.installing;
          _statusMessage = 'Memasang pembaruan & memulai ulang Sonara...';
        });
        break;
      case InstallLaunchResult.iosSideloadHandoff:
        setState(() {
          _phase = _UpdatePhase.desktopReady;
          _statusMessage =
              'File IPA siap dipasang lewat AltStore / SideStore / TrollStore.';
        });
        break;
      case InstallLaunchResult.started:
        setState(() {
          _phase = _UpdatePhase.idle;
          _statusMessage = null;
        });
        if (!widget.info.isMandatory) {
          Navigator.of(context).pop();
        }
        break;
      case InstallLaunchResult.permissionRequired:
        setState(() {
          _phase = _UpdatePhase.permissionRequired;
          _statusMessage =
              'Aktifkan izin "Instal aplikasi tidak dikenal" untuk Sonara, lalu ketuk Pasang Lagi.';
        });
        break;
      case InstallLaunchResult.desktopRevealed:
        setState(() {
          _phase = _UpdatePhase.desktopReady;
          _statusMessage =
              'File pembaruan sudah diunduh dan ditampilkan di folder.';
        });
        break;
      case InstallLaunchResult.pluginMissing:
        setState(() {
          _phase = _UpdatePhase.error;
          _statusMessage =
              'Modul pemasang Android belum aktif pada build lokal ini. Jalankan patch_android_updater.py lalu build ulang.';
        });
        break;
      case InstallLaunchResult.unsupportedPlatform:
        setState(() {
          _phase = _UpdatePhase.error;
          _statusMessage =
              'Pemasangan otomatis belum didukung pada perangkat ini.';
        });
        break;
      case InstallLaunchResult.failed:
        setState(() {
          _phase = _UpdatePhase.error;
          _statusMessage = 'Gagal membuka pemasang sistem. Ketuk Coba Lagi.';
        });
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sonaraSettingsProvider);
    final p = SonaraPalette.resolve(
      preset: settings.colorPreset,
      mode: settings.brightnessMode,
      systemBrightness: MediaQuery.platformBrightnessOf(context),
    );
    final items = widget.info.changelogItems;
    final percentText = _progress != null
        ? '${(_progress! * 100).round()}%'
        : '';
    final sizeText = _totalBytes > 0
        ? '${UpdateService.formatBytes(_receivedBytes)} / ${UpdateService.formatBytes(_totalBytes)}${percentText.isNotEmpty ? ' · $percentText' : ''}'
        : UpdateService.formatBytes(_receivedBytes);

    final primaryLabel = switch (_phase) {
      _UpdatePhase.idle => 'Update Sekarang',
      _UpdatePhase.downloading => 'Mengunduh $percentText'.trim(),
      _UpdatePhase.permissionRequired => 'Pasang Lagi',
      _UpdatePhase.installing => 'Membuka Pemasang...',
      _UpdatePhase.desktopReady => 'Buka Folder',
      _UpdatePhase.error => 'Coba Lagi',
    };

    return PopScope(
      canPop: !widget.info.isMandatory && !_isDownloading,
      child: Dialog(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo Sonara
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.border),
                    boxShadow: [
                      BoxShadow(
                        color: alphaColor(p.accent, 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: Image.asset(
                      'assets/images/sonara_logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => ColoredBox(
                        color: alphaColor(p.accent, 0.16),
                        child: Icon(
                          Icons.graphic_eq_rounded,
                          color: p.accent,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Nama Aplikasi
                Text(
                  'Sonara',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),

                // Badge Versi Terbaru
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: alphaColor(p.accent, 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    widget.info.assetSizeBytes > 0
                        ? 'v${widget.info.version} · ${UpdateService.formatBytes(widget.info.assetSizeBytes)}'
                        : 'v${widget.info.version}',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Apa saja yang diupdate
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 190),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.canvas,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Yang Baru',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (int i = 0; i < items.length; i++) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: p.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  items[i],
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 13.5,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (i < items.length - 1) const SizedBox(height: 6),
                        ],
                      ],
                    ),
                  ),
                ),

                // Progres unduhan langsung di dalam kartu
                if (_isDownloading || _phase == _UpdatePhase.installing) ...[
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: _phase == _UpdatePhase.installing ? null : _progress,
                      minHeight: 6,
                      backgroundColor: alphaColor(p.textPrimary, 0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _phase == _UpdatePhase.installing
                            ? 'Menyiapkan pemasangan...'
                            : 'Mengunduh pembaruan',
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      if (_isDownloading)
                        Text(
                          sizeText,
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                ],

                // Pesan status / izin / error
                if (_statusMessage != null &&
                    _phase != _UpdatePhase.installing) ...[
                  const SizedBox(height: 12),
                  Text(
                    _statusMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _phase == _UpdatePhase.error
                          ? Theme.of(context).colorScheme.error
                          : p.textSecondary,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // Tombol Update
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: alphaColor(p.accent, 0.5),
                      disabledForegroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: (_isDownloading ||
                            _phase == _UpdatePhase.installing)
                        ? null
                        : _startOrRetryUpdate,
                    child: Text(
                      primaryLabel,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),

                if (_isDownloading) ...[
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () {
                      _cancelToken?.cancel();
                    },
                    child: Text(
                      'Batal',
                      style: TextStyle(color: p.textSecondary),
                    ),
                  ),
                ] else if (!widget.info.isMandatory ||
                    _phase == _UpdatePhase.desktopReady) ...[
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      _phase == _UpdatePhase.desktopReady ? 'Tutup' : 'Nanti',
                      style: TextStyle(color: p.textSecondary),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
