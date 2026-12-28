import 'dart:convert';
import 'dart:io' show Directory, File, Platform;
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Atomic JSON vault stored under `<ApplicationSupport>/sonara_vault/`
/// with a SharedPreferences mirror so headless widget tests & web work cleanly.
class SonaraVault {
  static const String _mirrorPrefix = 'sonara_vault_v1::';
  static Directory? _cachedBaseDir;
  static bool _dirUnavailable = false;

  static bool get _isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static String sanitizeId(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return cleaned.isEmpty ? 'guest_local' : cleaned;
  }

  /// Generates a random 16-byte hex salt for local password hashing.
  static String generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Computes salted SHA-256 digest of a password.
  static String hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt::$password');
    return sha256.convert(bytes).toString();
  }

  static Future<Directory?> _vaultRoot() async {
    if (kIsWeb || _isTestEnv || _dirUnavailable) return null;
    if (_cachedBaseDir != null) return _cachedBaseDir;
    try {
      final support = await getApplicationSupportDirectory();
      final root = Directory(
        '${support.path}${Platform.pathSeparator}sonara_vault',
      );
      if (!await root.exists()) {
        await root.create(recursive: true);
      }
      _cachedBaseDir = root;
      return root;
    } catch (_) {
      _dirUnavailable = true;
      return null;
    }
  }

  static Future<Directory?> subDirectory(String relativeFolder) async {
    final root = await _vaultRoot();
    if (root == null) return null;
    final clean = relativeFolder
        .replaceAll('\\', '/')
        .split('/')
        .where((s) => s.isNotEmpty && s != '..')
        .join(Platform.pathSeparator);
    final dir = Directory('${root.path}${Platform.pathSeparator}$clean');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<File?> _resolveFile(String relativePath) async {
    final root = await _vaultRoot();
    if (root == null) return null;
    final parts = relativePath
        .replaceAll('\\', '/')
        .split('/')
        .where((s) => s.isNotEmpty && s != '..')
        .toList();
    if (parts.isEmpty) return null;
    final full = '${root.path}${Platform.pathSeparator}${parts.join(Platform.pathSeparator)}';
    final file = File(full);
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    return file;
  }

  static String userFilePath(String userId, String filename) {
    return 'users/${sanitizeId(userId)}/$filename';
  }

  /// Atomically writes JSON to disk (temp file + rename) and mirrors to SharedPreferences.
  static Future<void> writeJson(String relativePath, Object value) async {
    final encoded = jsonEncode(value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_mirrorPrefix$relativePath', encoded);
    } catch (_) {}

    final file = await _resolveFile(relativePath);
    if (file == null) return;
    try {
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(encoded, flush: true);
      if (await file.exists()) {
        await file.delete();
      }
      await tmp.rename(file.path);
    } catch (_) {
      try {
        await file.writeAsString(encoded, flush: true);
      } catch (_) {}
    }
  }

  /// Reads JSON from disk first, falling back to SharedPreferences mirror.
  static Future<dynamic> readJson(String relativePath) async {
    final file = await _resolveFile(relativePath);
    if (file != null) {
      try {
        if (await file.exists()) {
          final raw = await file.readAsString();
          if (raw.isNotEmpty) return jsonDecode(raw);
        }
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_mirrorPrefix$relativePath');
      if (raw != null && raw.isNotEmpty) {
        return jsonDecode(raw);
      }
    } catch (_) {}
    return null;
  }

  static Future<void> deleteJson(String relativePath) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_mirrorPrefix$relativePath');
    } catch (_) {}
    final file = await _resolveFile(relativePath);
    if (file != null) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }

  static Future<void> writeUserJson(
    String userId,
    String filename,
    Object value,
  ) =>
      writeJson(userFilePath(userId, filename), value);

  static Future<dynamic> readUserJson(String userId, String filename) =>
      readJson(userFilePath(userId, filename));

  /// Measures exact total bytes stored inside a vault subfolder (e.g. `downloads`, `audio_cache`, `image_cache`).
  static Future<int> measureFolderBytes(String folderName) async {
    final dir = await subDirectory(folderName);
    if (dir == null) return 0;
    int total = 0;
    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            total += await entity.length();
          } catch (_) {}
        }
      }
    } catch (_) {}
    return total;
  }

  /// Deletes all files inside a vault subfolder and returns bytes freed.
  static Future<int> clearFolder(String folderName) async {
    final dir = await subDirectory(folderName);
    if (dir == null) return 0;
    int freed = 0;
    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            freed += await entity.length();
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
    return freed;
  }

  /// Trims oldest files (LRU by lastModified) when folder exceeds `maxBytes`.
  static Future<int> pruneFolderToLimit(String folderName, int maxBytes) async {
    if (maxBytes <= 0) return 0;
    final dir = await subDirectory(folderName);
    if (dir == null) return 0;
    final files = <({File file, int size, DateTime modified})>[];
    int total = 0;
    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            final stat = await entity.stat();
            files.add((file: entity, size: stat.size, modified: stat.modified));
            total += stat.size;
          } catch (_) {}
        }
      }
    } catch (_) {}
    if (total <= maxBytes) return 0;
    files.sort((a, b) => a.modified.compareTo(b.modified));
    int freed = 0;
    for (final item in files) {
      if (total <= maxBytes) break;
      try {
        await item.file.delete();
        total -= item.size;
        freed += item.size;
      } catch (_) {}
    }
    return freed;
  }

  /// Lists all cached file paths in a folder (e.g., `audio_cache` or `downloads`).
  static Future<List<File>> listFolderFiles(String folderName) async {
    final dir = await subDirectory(folderName);
    if (dir == null) return const [];
    final result = <File>[];
    try {
      await for (final entity in dir.list(recursive: false, followLinks: false)) {
        if (entity is File) result.add(entity);
      }
    } catch (_) {}
    return result;
  }

  /// Full vault backup JSON (includes all SharedPreferences keys and vault JSON files).
  static Future<String> exportFullBackupJson() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> prefsDump = {};
    for (final k in prefs.getKeys()) {
      prefsDump[k] = prefs.get(k);
    }

    final Map<String, dynamic> vaultFiles = {};
    final root = await _vaultRoot();
    if (root != null) {
      try {
        await for (final entity in root.list(recursive: true, followLinks: false)) {
          if (entity is File && entity.path.endsWith('.json')) {
            final rel = entity.path
                .substring(root.path.length + 1)
                .replaceAll('\\', '/');
            try {
              vaultFiles[rel] = jsonDecode(await entity.readAsString());
            } catch (_) {}
          }
        }
      } catch (_) {}
    }

    return const JsonEncoder.withIndent('  ').convert({
      'format': 'sonara_vault_backup_v1',
      'exportedAt': DateTime.now().toIso8601String(),
      'prefs': prefsDump,
      'vault': vaultFiles,
    });
  }

  static Future<int> importFullBackupJson(
    String rawJson, {
    bool includeSettings = true,
  }) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) return 0;
    final prefs = await SharedPreferences.getInstance();
    int restored = 0;

    final Map<String, dynamic> prefsMap =
        decoded['format'] == 'sonara_vault_backup_v1'
            ? (decoded['prefs'] as Map<String, dynamic>? ?? const {})
            : decoded;

    for (final entry in prefsMap.entries) {
      if (!includeSettings && entry.key.contains('sonara_settings')) {
        continue;
      }
      final v = entry.value;
      if (v is String) {
        await prefs.setString(entry.key, v);
        restored++;
      } else if (v is bool) {
        await prefs.setBool(entry.key, v);
        restored++;
      } else if (v is int) {
        await prefs.setInt(entry.key, v);
        restored++;
      } else if (v is double) {
        await prefs.setDouble(entry.key, v);
        restored++;
      } else if (v is List) {
        await prefs.setStringList(
          entry.key,
          v.map((e) => e.toString()).toList(),
        );
        restored++;
      }
    }

    if (decoded['vault'] is Map<String, dynamic>) {
      final vaultMap = decoded['vault'] as Map<String, dynamic>;
      for (final entry in vaultMap.entries) {
        if (entry.value != null) {
          await writeJson(entry.key, entry.value!);
          restored++;
        }
      }
    }
    return restored;
  }
}
