import 'dart:io' show Platform;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';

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
}

class UpdateService {
  static const String currentVersion = '1.2.3';
  static const String githubReleasesApi =
      'https://api.github.com/repos/firzamaxsteel/Sonara/releases/latest';

  static final Dio _dio = Dio(
    BaseOptions(connectTimeout: const Duration(seconds: 6)),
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
      if (rv > lv) return true;
      if (rv < lv) return false;
    }
    return false;
  }

  static String _pickPlatformUrl(Map<String, dynamic> data) {
    if (!kIsWeb) {
      if (Platform.isAndroid) {
        return (data['apk_arm64_url'] as String?) ??
            (data['apk_arm32_url'] as String?) ??
            '';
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
    return (data['apk_arm64_url'] as String?) ??
        (data['windows_url'] as String?) ??
        '';
  }

  /// Checks Cloudflare Worker `/api/releases/latest` first; falls back to
  /// GitHub Releases (`firzamaxsteel/Sonara`) so every user gets auto-updates
  /// on launch regardless of role or Worker config.
  static Future<AppReleaseInfo?> checkForUpdates(String apiBaseUrl) async {
    final trimmed = apiBaseUrl.trim();
    if (trimmed.isNotEmpty) {
      try {
        final cleanBase = trimmed.replaceAll(RegExp(r'/+$'), '');
        final res = await _dio.get('$cleanBase/api/releases/latest');
        final data = res.data as Map<String, dynamic>;
        final latest = (data['version'] as String?) ?? currentVersion;
        final changelog =
            (data['changelog'] as String?) ?? 'Pembaruan Sonara tersedia.';
        final url = _pickPlatformUrl(data);
        final mandatory = (data['is_mandatory'] as bool?) ?? false;
        return AppReleaseInfo(
          version: latest,
          changelog: changelog,
          downloadUrl: url,
          hasUpdate: isNewerVersion(latest, currentVersion),
          isMandatory: mandatory,
        );
      } catch (_) {
        // Fall through to GitHub Releases fallback
      }
    }

    try {
      final res = await _dio.get(
        githubReleasesApi,
        options: Options(headers: {'Accept': 'application/vnd.github+json'}),
      );
      final data = res.data as Map<String, dynamic>;
      final rawTag = (data['tag_name'] as String?) ?? currentVersion;
      final latest = rawTag.replaceFirst(RegExp(r'^[vV]'), '');
      final changelog =
          (data['body'] as String?)?.trim().isNotEmpty == true
              ? (data['body'] as String).trim()
              : 'Pembaruan terbaru Sonara tersedia.';
      final assets = (data['assets'] as List?) ?? const [];
      String url = (data['html_url'] as String?) ?? '';

      for (final a in assets) {
        if (a is! Map) continue;
        final name = ((a['name'] as String?) ?? '').toLowerCase();
        final dl = (a['browser_download_url'] as String?) ?? '';
        if (dl.isEmpty) continue;
        if (!kIsWeb && Platform.isAndroid && name.endsWith('.apk')) {
          url = dl;
          break;
        }
        if (!kIsWeb &&
            Platform.isWindows &&
            (name.endsWith('.exe') || name.endsWith('.msix') || name.endsWith('.zip'))) {
          url = dl;
          break;
        }
        if (!kIsWeb && Platform.isMacOS && name.endsWith('.dmg')) {
          url = dl;
          break;
        }
      }

      return AppReleaseInfo(
        version: latest,
        changelog: changelog,
        downloadUrl: url,
        hasUpdate: isNewerVersion(latest, currentVersion),
        isMandatory: changelog.toLowerCase().contains('[wajib]'),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> openDownloadUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
