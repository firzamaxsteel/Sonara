import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static Future<void> saveJson(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
  }

  static Future<dynamic> readJson(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  static Future<String> exportAllBackupJson() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> dump = {};
    for (final k in prefs.getKeys()) {
      dump[k] = prefs.get(k);
    }
    return const JsonEncoder.withIndent('  ').convert(dump);
  }

  static Future<int> importAllBackupJson(
    String rawJson, {
    bool includeSettings = true,
  }) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) return 0;
    final prefs = await SharedPreferences.getInstance();
    int restored = 0;
    for (final entry in decoded.entries) {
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
    return restored;
  }

  static Future<int> estimateStorageBytes() async {
    final prefs = await SharedPreferences.getInstance();
    int total = 0;
    for (final k in prefs.getKeys()) {
      final v = prefs.get(k);
      total += k.length + (v?.toString().length ?? 0);
    }
    return total;
  }
}
