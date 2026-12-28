import 'dart:io' show Directory, File, Platform, Process, ProcessStartMode, exit;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart'
    show MethodChannel, MissingPluginException, PlatformException;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class AppReleaseInfo {
  final String version;
  final String changelog;
  final String downloadUrl;
  final bool hasUpdate;
  final bool isMandatory;
  final int assetSizeBytes;

  const AppReleaseInfo({
    required this.version,
    required this.changelog,
    required this.hasUpdate,
    this.downloadUrl = '',
    this.isMandatory = false,
    this.assetSizeBytes = 0,
  });

  List<String> get changelogItems => UpdateService.formatChangelogLines(changelog);
}

enum InstallLaunchResult {
  started,
  restartingApp,
  permissionRequired,
  iosSideloadHandoff,
  desktopRevealed,
  unsupportedPlatform,
  pluginMissing,
  failed,
}

class UpdateService {
  static const String fallbackVersion = '1.3.0';
  static String _cachedInstalledVersion = fallbackVersion;
  static bool _versionLoaded = false;

  /// Dynamic installed version (reads binary metadata via PackageInfo on startup).
  static String get currentVersion => _cachedInstalledVersion;

  static const String _updatesSubdir = 'updates';
  static const MethodChannel _installerChannel =
      MethodChannel('com.sonara/app_installer');

  static const String _githubReleasesApi =
      'https://api.github.com/repos/firzamaxsteel/Sonara/releases/latest';

  static final Dio _apiDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  static final Dio _downloadDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(minutes: 5),
      followRedirects: true,
      maxRedirects: 5,
    ),
  );

  /// Reads the real package version from Android/iOS/Windows/macOS metadata.
  static Future<String> getInstalledVersion() async {
    if (_versionLoaded) return _cachedInstalledVersion;
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.trim().isNotEmpty) {
        _cachedInstalledVersion = info.version.trim();
      }
      _versionLoaded = true;
    } catch (_) {
      _cachedInstalledVersion = fallbackVersion;
    }
    return _cachedInstalledVersion;
  }

  static bool isNewerVersion(String remote, String local) {
    List<int> parse(String v) {
      final clean = v.replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
      return clean
          .split('.')
          .map((e) => int.tryParse(e.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
          .toList();
    }

    final r = parse(remote);
    final l = parse(local);
    final len = r.length > l.length ? r.length : l.length;
    for (int i = 0; i < len; i++) {
      final rv = i < r.length ? r[i] : 0;
      final lv = i < l.length ? l[i] : 0;
      if (rv > lv) return true;
      if (rv < lv) return false;
    }
    return false;
  }

  static List<String> formatChangelogLines(String raw) {
    final lines = <String>[];
    for (final original in raw.split(RegExp(r'\r?\n'))) {
      var line = original.trim();
      if (line.isEmpty) continue;
      final lower = line.toLowerCase();
      if (lower.startsWith('## what') ||
          lower.startsWith('**full changelog') ||
          lower.startsWith('full changelog:') ||
          lower.startsWith('<!--')) {
        continue;
      }
      line = line.replaceAll('[wajib]', '').replaceAll('[WAJIB]', '').trim();
      line = line.replaceFirst(RegExp(r'^#{1,6}\s*'), '');
      line = line.replaceFirst(RegExp(r'^[-*•]\s*'), '');
      line = line.replaceAll(RegExp(r'\s+in\s+https?://\S+$'), '');
      line = line.replaceAll(RegExp(r'https?://github\.com/\S+'), '');
      line = line.replaceAll(RegExp(r'\*\*'), '').trim();
      line = line.replaceAll(RegExp(r'\s+by\s+@\S+$'), '').trim();
      if (line.isNotEmpty) {
        lines.add(line);
      }
    }
    if (lines.isEmpty) {
      return const ['Peningkatan performa dan perbaikan bug terbaru.'];
    }
    return lines;
  }

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static Future<List<String>> _getAndroidAbis() async {
    if (kIsWeb || !Platform.isAndroid) return const [];
    try {
      final raw =
          await _installerChannel.invokeMethod<List<dynamic>>('getSupportedAbis');
      if (raw != null && raw.isNotEmpty) {
        return raw.map((e) => e.toString().toLowerCase()).toList();
      }
    } on MissingPluginException {
      // Fallback
    } on PlatformException {
      // Fallback
    }
    return const ['arm64-v8a', 'armeabi-v7a'];
  }

  static ({String url, int size}) _pickWorkerAsset(
    Map<String, dynamic> data,
    List<String> androidAbis,
  ) {
    final size = (data['size_bytes'] as num?)?.toInt() ?? 0;
    if (!kIsWeb) {
      if (Platform.isAndroid) {
        final arm64 = (data['apk_arm64_url'] as String?) ?? '';
        final arm32 = (data['apk_arm32_url'] as String?) ?? '';
        if (androidAbis.isNotEmpty &&
            androidAbis.first.contains('armeabi') &&
            arm32.isNotEmpty) {
          return (url: arm32, size: size);
        }
        if (arm64.isNotEmpty) return (url: arm64, size: size);
        if (arm32.isNotEmpty) return (url: arm32, size: size);
        return (url: '', size: 0);
      }
      if (Platform.isWindows) {
        return (url: (data['windows_url'] as String?) ?? '', size: size);
      }
      if (Platform.isMacOS) {
        return (url: (data['macos_url'] as String?) ?? '', size: size);
      }
      if (Platform.isIOS) {
        return (url: (data['ios_url'] as String?) ?? '', size: size);
      }
    }
    return (url: '', size: 0);
  }

  static ({String url, int size}) _pickGithubAsset(
    List<dynamic> assets,
    List<String> androidAbis,
  ) {
    if (kIsWeb) return (url: '', size: 0);
    final valid = <({String name, String url, int size})>[];
    for (final a in assets) {
      if (a is! Map) continue;
      final name = ((a['name'] as String?) ?? '').toLowerCase();
      final dl = (a['browser_download_url'] as String?) ?? '';
      final sz = (a['size'] as num?)?.toInt() ?? 0;
      if (name.isNotEmpty && dl.isNotEmpty) {
        valid.add((name: name, url: dl, size: sz));
      }
    }

    if (Platform.isAndroid) {
      final apks = valid.where((a) => a.name.endsWith('.apk')).toList();
      if (apks.isEmpty) return (url: '', size: 0);
      for (final abi in androidAbis) {
        for (final apk in apks) {
          if (apk.name.contains(abi)) return (url: apk.url, size: apk.size);
        }
      }
      for (final hint in const ['universal', 'arm64-v8a', 'armeabi-v7a']) {
        for (final apk in apks) {
          if (apk.name.contains(hint)) return (url: apk.url, size: apk.size);
        }
      }
      return (url: apks.first.url, size: apks.first.size);
    }

    if (Platform.isWindows) {
      for (final a in valid) {
        if (a.name.endsWith('.exe') ||
            a.name.endsWith('.msix') ||
            (a.name.contains('windows') && a.name.endsWith('.zip'))) {
          return (url: a.url, size: a.size);
        }
      }
      return (url: '', size: 0);
    }

    if (Platform.isMacOS) {
      for (final a in valid) {
        if (a.name.endsWith('.dmg') ||
            (a.name.contains('macos') && a.name.endsWith('.zip'))) {
          return (url: a.url, size: a.size);
        }
      }
      return (url: '', size: 0);
    }

    if (Platform.isIOS) {
      for (final a in valid) {
        if (a.name.endsWith('.ipa')) {
          return (url: a.url, size: a.size);
        }
      }
      return (url: '', size: 0);
    }

    return (url: '', size: 0);
  }

  static Future<AppReleaseInfo?> checkForUpdates(String apiBaseUrl) async {
    final installed = await getInstalledVersion();
    final androidAbis = await _getAndroidAbis();
    final trimmed = apiBaseUrl.trim();
    if (trimmed.isNotEmpty) {
      try {
        final cleanBase = trimmed.replaceAll(RegExp(r'/+$'), '');
        final res = await _apiDio.get('$cleanBase/api/releases/latest');
        final data = res.data as Map<String, dynamic>;
        final latest = ((data['version'] as String?) ?? installed)
            .replaceFirst(RegExp(r'^[vV]'), '');
        final changelog =
            (data['changelog'] as String?) ?? 'Pembaruan Sonara tersedia.';
        final picked = _pickWorkerAsset(data, androidAbis);
        final mandatory = (data['is_mandatory'] as bool?) ?? false;
        return AppReleaseInfo(
          version: latest,
          changelog: changelog,
          downloadUrl: picked.url,
          assetSizeBytes: picked.size,
          hasUpdate: isNewerVersion(latest, installed),
          isMandatory: mandatory,
        );
      } catch (_) {
        // Fallback ke endpoint rilis cadangan.
      }
    }

    try {
      final res = await _apiDio.get(
        _githubReleasesApi,
        options: Options(headers: {'Accept': 'application/vnd.github+json'}),
      );
      final data = res.data as Map<String, dynamic>;
      final rawTag = (data['tag_name'] as String?) ?? installed;
      final latest = rawTag.replaceFirst(RegExp(r'^[vV]'), '');
      final rawBody = (data['body'] as String?)?.trim() ?? '';
      final changelog = rawBody.isNotEmpty
          ? rawBody
          : 'Peningkatan performa dan perbaikan bug terbaru.';
      final assets = (data['assets'] as List?) ?? const [];
      final picked = _pickGithubAsset(assets, androidAbis);

      return AppReleaseInfo(
        version: latest,
        changelog: changelog,
        downloadUrl: picked.url,
        assetSizeBytes: picked.size,
        hasUpdate: isNewerVersion(latest, installed),
        isMandatory: rawBody.toLowerCase().contains('[wajib]'),
      );
    } catch (_) {
      return null;
    }
  }

  static String _extensionFromUrl(String url) {
    final lower = url.toLowerCase().split('?').first;
    for (final ext in const ['.apk', '.ipa', '.exe', '.msix', '.dmg', '.zip']) {
      if (lower.endsWith(ext)) return ext;
    }
    if (!kIsWeb && Platform.isAndroid) return '.apk';
    if (!kIsWeb && Platform.isIOS) return '.ipa';
    return '.zip';
  }

  static Future<Directory> _updatesDirectory() async {
    final base = await getTemporaryDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}$_updatesSubdir');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<void> cleanupOldUpdateFiles() async {
    if (kIsWeb) return;
    try {
      final base = await getTemporaryDirectory();
      final dir = Directory('${base.path}${Platform.pathSeparator}$_updatesSubdir');
      if (!await dir.exists()) return;
      await for (final entity in dir.list()) {
        try {
          if (entity is File) await entity.delete();
          if (entity is Directory) await entity.delete(recursive: true);
        } catch (_) {}
      }
    } catch (_) {}
  }

  static Future<String> downloadUpdate(
    AppReleaseInfo info, {
    required void Function(double? progress, int receivedBytes, int totalBytes)
        onProgress,
    CancelToken? cancelToken,
  }) async {
    if (kIsWeb || info.downloadUrl.trim().isEmpty) {
      throw StateError('Tautan pembaruan tidak tersedia untuk perangkat ini.');
    }

    final dir = await _updatesDirectory();
    final safeVersion = info.version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final ext = _extensionFromUrl(info.downloadUrl);
    final finalPath =
        '${dir.path}${Platform.pathSeparator}sonara-update-v$safeVersion$ext';
    final partPath = '$finalPath.part';

    final partFile = File(partPath);
    if (await partFile.exists()) {
      await partFile.delete();
    }

    try {
      await _downloadDio.download(
        info.downloadUrl,
        partPath,
        cancelToken: cancelToken,
        deleteOnError: true,
        options: Options(
          headers: const {'Accept': 'application/octet-stream'},
          responseType: ResponseType.stream,
        ),
        onReceiveProgress: (received, total) {
          final effectiveTotal = total > 0 ? total : info.assetSizeBytes;
          if (effectiveTotal > 0) {
            final ratio = (received / effectiveTotal).clamp(0.0, 1.0);
            onProgress(ratio, received, effectiveTotal);
          } else {
            onProgress(null, received, 0);
          }
        },
      );
    } on DioException catch (e) {
      if (await partFile.exists()) await partFile.delete();
      if (e.type == DioExceptionType.cancel) rethrow;
      throw StateError('Unduhan terhenti. Periksa koneksi lalu coba lagi.');
    }

    if (!await partFile.exists() || await partFile.length() < 50 * 1024) {
      if (await partFile.exists()) await partFile.delete();
      throw StateError('File pembaruan tidak lengkap atau rusak.');
    }

    final finalFile = File(finalPath);
    if (await finalFile.exists()) await finalFile.delete();
    await partFile.rename(finalPath);
    return finalPath;
  }

  /// Installs the downloaded update across all 4 OSes:
  /// - Android: triggers native PackageInstaller via MethodChannel.
  /// - Windows: extracts ZIP & launches detached updater script to swap files & relaunch `sonara.exe`.
  /// - macOS: extracts `.app` bundle & launches detached shell script to swap `.app` & `open`.
  /// - iOS: hands off downloaded `.ipa` to AltStore/SideStore scheme without opening GitHub web.
  static Future<InstallLaunchResult> installDownloadedFile(
    String filePath, {
    String? sourceDownloadUrl,
  }) async {
    if (kIsWeb) return InstallLaunchResult.unsupportedPlatform;

    if (Platform.isAndroid) {
      try {
        final status = await _installerChannel.invokeMethod<String>(
          'installApk',
          {'path': filePath},
        );
        if (status == 'STARTED') return InstallLaunchResult.started;
        if (status == 'PERMISSION_REQUIRED') {
          return InstallLaunchResult.permissionRequired;
        }
        return InstallLaunchResult.failed;
      } on MissingPluginException {
        return InstallLaunchResult.pluginMissing;
      } on PlatformException {
        return InstallLaunchResult.failed;
      }
    }

    if (Platform.isWindows) {
      return _installWindowsSelfUpdate(filePath);
    }

    if (Platform.isMacOS) {
      return _installMacOsSelfUpdate(filePath);
    }

    if (Platform.isIOS) {
      try {
        if (sourceDownloadUrl != null && sourceDownloadUrl.isNotEmpty) {
          final altUri = Uri.parse(
            'altstore://install?url=${Uri.encodeComponent(sourceDownloadUrl)}',
          );
          if (await canLaunchUrl(altUri)) {
            await launchUrl(altUri, mode: LaunchMode.externalApplication);
            return InstallLaunchResult.iosSideloadHandoff;
          }
        }
        return InstallLaunchResult.iosSideloadHandoff;
      } catch (_) {
        return InstallLaunchResult.iosSideloadHandoff;
      }
    }

    return InstallLaunchResult.unsupportedPlatform;
  }

  static Future<InstallLaunchResult> _installWindowsSelfUpdate(
    String filePath,
  ) async {
    try {
      final winPath = filePath.replaceAll('/', '\\');
      if (winPath.toLowerCase().endsWith('.exe')) {
        await Process.start(winPath, const [], mode: ProcessStartMode.detached);
        return InstallLaunchResult.restartingApp;
      }
      if (winPath.toLowerCase().endsWith('.zip')) {
        final exeFile = File(Platform.resolvedExecutable);
        final installDir = exeFile.parent.path;
        final stageDir =
            '${File(filePath).parent.path}${Platform.pathSeparator}stage_win';
        final stage = Directory(stageDir);
        if (await stage.exists()) await stage.delete(recursive: true);
        await stage.create(recursive: true);

        final extractRes = await Process.run('powershell', [
          '-NoProfile',
          '-Command',
          'Expand-Archive -Path "$winPath" -DestinationPath "$stageDir" -Force',
        ]);
        if (extractRes.exitCode != 0) {
          await Process.run('explorer.exe', ['/select,', winPath]);
          return InstallLaunchResult.desktopRevealed;
        }

        final scriptFile = File(
          '${File(filePath).parent.path}${Platform.pathSeparator}apply_sonara_update.cmd',
        );
        final exeName = exeFile.uri.pathSegments.last;
        final bat = '@echo off\r\n'
            'timeout /t 2 /nobreak >nul\r\n'
            'xcopy /E /I /Y "$stageDir\\*" "$installDir\\" >nul\r\n'
            'start "" "$installDir\\$exeName"\r\n'
            'rmdir /S /Q "$stageDir"\r\n'
            'del "%~f0"\r\n';
        await scriptFile.writeAsString(bat);
        await Process.start(
          'cmd.exe',
          ['/c', scriptFile.path],
          mode: ProcessStartMode.detached,
        );
        Future<void>.delayed(
          const Duration(milliseconds: 350),
          () => exit(0),
        );
        return InstallLaunchResult.restartingApp;
      }
      await Process.run('explorer.exe', ['/select,', winPath]);
      return InstallLaunchResult.desktopRevealed;
    } catch (_) {
      return InstallLaunchResult.failed;
    }
  }

  static Future<InstallLaunchResult> _installMacOsSelfUpdate(
    String filePath,
  ) async {
    try {
      if (filePath.toLowerCase().endsWith('.zip')) {
        final exePath = Platform.resolvedExecutable;
        final appIdx = exePath.indexOf('.app/');
        if (appIdx != -1) {
          final currentAppBundle = exePath.substring(0, appIdx + 4);
          final stageDir = '${File(filePath).parent.path}/stage_macos';
          final stage = Directory(stageDir);
          if (await stage.exists()) await stage.delete(recursive: true);
          await stage.create(recursive: true);

          final unzip = await Process.run('unzip', ['-o', filePath, '-d', stageDir]);
          if (unzip.exitCode == 0) {
            final scriptFile = File('${File(filePath).parent.path}/apply_sonara_update.sh');
            final sh = '#!/bin/sh\n'
                'sleep 1.5\n'
                'NEW_APP=\$(find "$stageDir" -maxdepth 2 -name "*.app" | head -n 1)\n'
                'if [ -n "\$NEW_APP" ]; then\n'
                '  rm -rf "$currentAppBundle"\n'
                '  cp -R "\$NEW_APP" "$currentAppBundle"\n'
                '  open "$currentAppBundle"\n'
                'fi\n'
                'rm -rf "$stageDir"\n'
                'rm -f "\$0"\n';
            await scriptFile.writeAsString(sh);
            await Process.run('chmod', ['+x', scriptFile.path]);
            await Process.start(
              '/bin/sh',
              [scriptFile.path],
              mode: ProcessStartMode.detached,
            );
            Future<void>.delayed(
              const Duration(milliseconds: 350),
              () => exit(0),
            );
            return InstallLaunchResult.restartingApp;
          }
        }
      }
      await Process.run('open', ['-R', filePath]);
      return InstallLaunchResult.desktopRevealed;
    } catch (_) {
      return InstallLaunchResult.failed;
    }
  }
}
