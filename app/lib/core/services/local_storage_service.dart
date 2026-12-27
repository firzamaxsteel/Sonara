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
}
