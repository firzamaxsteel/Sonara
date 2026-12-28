import 'dart:io' show Directory, File, Platform, Process;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart'
    show MethodChannel, MissingPluginException, PlatformException;
import 'package:path_provider/path_provider.dart';

class AppReleaseInfo {
  final String version;
  final String changelog;
  final String downloadUrl;
  final bool hasUpdate;
  final bool isMandatory;

  const AppReleaseInfo({
    required this.version,
    required this.changelog,
    required this.hasUpdate,
    this.downloadUrl = '',
    this.isMandatory = false,
  });

  List<String> get changelogItems => UpdateService.formatChangelogLines(changelog);
}

enum InstallLaunchResult {
  started,
  permissionRequired,
  desktopRevealed,
  unsupportedPlatform,
  pluginMissing,
  failed,
}

class UpdateService {
  static const String currentVersion = '1.2.12';
  static const String _updatesSubdir = 'updates';
  static const MethodChannel _installerChannel =
      MethodChannel('com.sonara/app_installer');

  // Sumber rilis di balik layar (tidak pernah dibuka ke browser/GitHub).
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
      if (rv > lv) {
        return true;
      }
      if (rv < lv) {
        return false;
      }
    }
    return false;
  }

  /// Membersihkan teks changelog dari tautan GitHub atau format markdown mentah.
  static List<String> formatChangelogLines(String raw) {
    final lines = <String>[];
    for (final original in raw.split(RegExp(r'\r?\n'))) {
      var line = original.trim();
      if (line.isEmpty) {
        continue;
      }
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
    if (bytes <= 0) {
      return '0 B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static Future<List<String>> _getAndroidAbis() async {
    if (kIsWeb || !Platform.isAndroid) {
      return const [];
    }
    try {
      final raw =
          await _installerChannel.invokeMethod<List<dynamic>>('getSupportedAbis');
      if (raw != null && raw.isNotEmpty) {
        return raw.map((e) => e.toString().toLowerCase()).toList();
      }
    } on MissingPluginException {
      // Fallback ke arsitektur default jika native channel belum dipatch.
    } on PlatformException {
      // Fallback ke arsitektur default.
    }
    return const ['arm64-v8a', 'armeabi-v7a'];
  }

  static String _pickWorkerUrl(
    Map<String, dynamic> data,
    List<String> androidAbis,
  ) {
    if (!kIsWeb) {
      if (Platform.isAndroid) {
        final arm64 = (data['apk_arm64_url'] as String?) ?? '';
        final arm32 = (data['apk_arm32_url'] as String?) ?? '';
        if (androidAbis.isNotEmpty &&
            androidAbis.first.contains('armeabi') &&
            arm32.isNotEmpty) {
          return arm32;
        }
        if (arm64.isNotEmpty) {
          return arm64;
        }
        if (arm32.isNotEmpty) {
          return arm32;
        }
        return '';
      }
      if (Platform.isWindows) {
        return (data['windows_url'] as String?) ?? '';
      }
      if (Platform.isMacOS) {
        return (data['macos_url'] as String?) ?? '';
      }
      if (Platform.isIOS) {
        return (data['ios_url'] as String?) ?? '';
      }
    }
    return '';
  }

  static String _pickAssetUrl(
    List<dynamic> assets,
    List<String> androidAbis,
  ) {
    if (kIsWeb) {
      return '';
    }
    final valid = <({String name, String url})>[];
    for (final a in assets) {
      if (a is! Map) {
        continue;
      }
      final name = ((a['name'] as String?) ?? '').toLowerCase();
      final dl = (a['browser_download_url'] as String?) ?? '';
      if (name.isNotEmpty && dl.isNotEmpty) {
        valid.add((name: name, url: dl));
      }
    }

    if (Platform.isAndroid) {
      final apks = valid.where((a) => a.name.endsWith('.apk')).toList();
      if (apks.isEmpty) {
        return '';
      }
      // Prioritas cocokkan ABI perangkat agar APK pasti bisa terpasang.
      for (final abi in androidAbis) {
        for (final apk in apks) {
          if (apk.name.contains(abi)) {
            return apk.url;
          }
        }
      }
      for (final hint in const ['universal', 'arm64-v8a', 'armeabi-v7a']) {
        for (final apk in apks) {
          if (apk.name.contains(hint)) {
            return apk.url;
          }
        }
      }
      return apks.first.url;
    }

    if (Platform.isWindows) {
      for (final a in valid) {
        if (a.name.endsWith('.exe') ||
            a.name.endsWith('.msix') ||
            (a.name.contains('windows') && a.name.endsWith('.zip'))) {
          return a.url;
        }
      }
      return '';
    }

    if (Platform.isMacOS) {
      for (final a in valid) {
        if (a.name.endsWith('.dmg') ||
            (a.name.contains('macos') && a.name.endsWith('.zip'))) {
          return a.url;
        }
      }
      return '';
    }

    return '';
  }

  /// Mengecek pembaruan di latar belakang: Worker `/api/releases/latest` lebih dulu,
  /// lalu fallback diam-diam ke endpoint rilis publik untuk mengambil file APK/installer.
  static Future<AppReleaseInfo?> checkForUpdates(String apiBaseUrl) async {
    final androidAbis = await _getAndroidAbis();
    final trimmed = apiBaseUrl.trim();
    if (trimmed.isNotEmpty) {
      try {
        final cleanBase = trimmed.replaceAll(RegExp(r'/+$'), '');
        final res = await _apiDio.get('$cleanBase/api/releases/latest');
        final data = res.data as Map<String, dynamic>;
        final latest = ((data['version'] as String?) ?? currentVersion)
            .replaceFirst(RegExp(r'^[vV]'), '');
        final changelog =
            (data['changelog'] as String?) ?? 'Pembaruan Sonara tersedia.';
        final url = _pickWorkerUrl(data, androidAbis);
        final mandatory = (data['is_mandatory'] as bool?) ?? false;
        return AppReleaseInfo(
          version: latest,
          changelog: changelog,
          downloadUrl: url,
          hasUpdate: isNewerVersion(latest, currentVersion),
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
      final rawTag = (data['tag_name'] as String?) ?? currentVersion;
      final latest = rawTag.replaceFirst(RegExp(r'^[vV]'), '');
      final rawBody = (data['body'] as String?)?.trim() ?? '';
      final changelog = rawBody.isNotEmpty
          ? rawBody
          : 'Peningkatan performa dan perbaikan bug terbaru.';
      final assets = (data['assets'] as List?) ?? const [];
      final url = _pickAssetUrl(assets, androidAbis);

      return AppReleaseInfo(
        version: latest,
        changelog: changelog,
        downloadUrl: url,
        hasUpdate: isNewerVersion(latest, currentVersion),
        isMandatory: rawBody.toLowerCase().contains('[wajib]'),
      );
    } catch (_) {
      return null;
    }
  }

  static String _extensionFromUrl(String url) {
    final lower = url.toLowerCase().split('?').first;
    for (final ext in const ['.apk', '.exe', '.msix', '.dmg', '.zip']) {
      if (lower.endsWith(ext)) {
        return ext;
      }
    }
    if (!kIsWeb && Platform.isAndroid) {
      return '.apk';
    }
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

  /// Menghapus sisa file APK/installer lama agar penyimpanan tetap lega.
  static Future<void> cleanupOldUpdateFiles() async {
    if (kIsWeb) {
      return;
    }
    try {
      final base = await getTemporaryDirectory();
      final dir = Directory('${base.path}${Platform.pathSeparator}$_updatesSubdir');
      if (!await dir.exists()) {
        return;
      }
      await for (final entity in dir.list()) {
        if (entity is File) {
          try {
            await entity.delete();
          } catch (_) {
            // Abaikan jika file masih terkunci sistem.
          }
        }
      }
    } catch (_) {
      // Abaikan saat startup / mode test.
    }
  }

  /// Mengunduh file update langsung di dalam aplikasi tanpa membuka browser.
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
          if (total > 0) {
            final ratio = (received / total).clamp(0.0, 1.0);
            onProgress(ratio, received, total);
          } else {
            onProgress(null, received, total);
          }
        },
      );
    } on DioException catch (e) {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      if (e.type == DioExceptionType.cancel) {
        rethrow;
      }
      throw StateError('Unduhan terhenti. Periksa koneksi lalu coba lagi.');
    }

    if (!await partFile.exists() || await partFile.length() < 50 * 1024) {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      throw StateError('File pembaruan tidak lengkap atau rusak.');
    }

    final finalFile = File(finalPath);
    if (await finalFile.exists()) {
      await finalFile.delete();
    }
    await partFile.rename(finalPath);
    return finalPath;
  }

  /// Membuka pemasang bawaan Android langsung dari file APK lokal,
  /// atau membuka folder hasil unduhan di Windows/macOS.
  static Future<InstallLaunchResult> installDownloadedFile(
    String filePath,
  ) async {
    if (kIsWeb) {
      return InstallLaunchResult.unsupportedPlatform;
    }

    if (Platform.isAndroid) {
      try {
        final status = await _installerChannel.invokeMethod<String>(
          'installApk',
          {'path': filePath},
        );
        if (status == 'STARTED') {
          return InstallLaunchResult.started;
        }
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
      try {
        final winPath = filePath.replaceAll('/', '\\');
        await Process.run('explorer.exe', ['/select,', winPath]);
        return InstallLaunchResult.desktopRevealed;
      } catch (_) {
        return InstallLaunchResult.failed;
      }
    }

    if (Platform.isMacOS) {
      try {
        await Process.run('open', ['-R', filePath]);
        return InstallLaunchResult.desktopRevealed;
      } catch (_) {
        return InstallLaunchResult.failed;
      }
    }

    return InstallLaunchResult.unsupportedPlatform;
  }
}
