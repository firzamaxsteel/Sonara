import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'sonara_vault.dart';

class StorageBreakdown {
  final int downloadsBytes;
  final int audioCacheBytes;
  final int imageCacheBytes;
  final int vaultDataBytes;

  const StorageBreakdown({
    this.downloadsBytes = 0,
    this.audioCacheBytes = 0,
    this.imageCacheBytes = 0,
    this.vaultDataBytes = 0,
  });

  int get totalBytes =>
      downloadsBytes + audioCacheBytes + imageCacheBytes + vaultDataBytes;
}

class LocalStorageService {
  static Future<void> saveJson(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
    await SonaraVault.writeJson('kv/${SonaraVault.sanitizeId(key)}.json', value);
  }

  static Future<dynamic> readJson(String key) async {
    final fromVault = await SonaraVault.readJson(
      'kv/${SonaraVault.sanitizeId(key)}.json',
    );
    if (fromVault != null) return fromVault;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  static Future<String> exportAllBackupJson() =>
      SonaraVault.exportFullBackupJson();

  static Future<int> importAllBackupJson(
    String rawJson, {
    bool includeSettings = true,
  }) =>
      SonaraVault.importFullBackupJson(
        rawJson,
        includeSettings: includeSettings,
      );

  static Future<StorageBreakdown> measureRealStorage() async {
    final dl = await SonaraVault.measureFolderBytes('downloads');
    final ac = await SonaraVault.measureFolderBytes('audio_cache');
    final ic = await SonaraVault.measureFolderBytes('image_cache');
    final prefs = await SharedPreferences.getInstance();
    int dataBytes = 0;
    for (final k in prefs.getKeys()) {
      final v = prefs.get(k);
      dataBytes += k.length + (v?.toString().length ?? 0);
    }
    return StorageBreakdown(
      downloadsBytes: dl,
      audioCacheBytes: ac,
      imageCacheBytes: ic,
      vaultDataBytes: dataBytes,
    );
  }

  static Future<int> estimateStorageBytes() async {
    final b = await measureRealStorage();
    return b.totalBytes;
  }

  static Future<int> clearDownloads() => SonaraVault.clearFolder('downloads');
  static Future<int> clearAudioCache() => SonaraVault.clearFolder('audio_cache');
  static Future<int> clearImageCache() => SonaraVault.clearFolder('image_cache');

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
