import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_save.dart';

class SaveManager {
  static const _listKey = 'save_list';
  static const _prefix = 'game_save_';

  // ── Public API ───────────────────────────────────────────────────────────────

  /// All saves sorted newest-played first.
  static Future<List<GameSave>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final saves = _ids(prefs)
        .map((id) => _loadOne(prefs, id))
        .whereType<GameSave>()
        .toList();
    saves.sort((a, b) => b.lastPlayedAt.compareTo(a.lastPlayedAt));
    return saves;
  }

  static Future<GameSave?> loadById(String id) async {
    final prefs = await SharedPreferences.getInstance();
    return _loadOne(prefs, id);
  }

  static Future<void> persist(GameSave save) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix${save.id}', jsonEncode(save.toJson()));
    final ids = _ids(prefs);
    if (!ids.contains(save.id)) {
      ids.add(save.id);
      await prefs.setString(_listKey, jsonEncode(ids));
    }
  }

  static Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix$id');
    final ids = _ids(prefs)..remove(id);
    await prefs.setString(_listKey, jsonEncode(ids));
  }

  /// One-time migration from the old single-save SharedPreferences layout.
  /// Handles the case where the app folder name changed (my_dm → MyDM),
  /// which causes the plugin to read/write from a fresh directory.
  static Future<void> migrateIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(_listKey)) return; // already migrated

    // The window-title rename moved storage from "my_dm" to "MyDM".
    // Read the legacy file directly from disk.
    final legacyData = await _readLegacyPrefsFile();
    final charRaw = legacyData?['flutter.character'] as String?
        ?? prefs.getString('character'); // fallback: same-folder legacy
    if (charRaw == null) return;

    try {
      final charMap = jsonDecode(charRaw) as Map<String, dynamic>;
      final charName = charMap['name'] as String? ?? '';
      final now = DateTime.now().toIso8601String();

      final notesRaw = legacyData?['flutter.campaign_notes'] as String?
          ?? prefs.getString('campaign_notes') ?? '';
      final logRaw = legacyData?['flutter.adventure_log'] as String?
          ?? prefs.getString('adventure_log');

      final saveMap = <String, dynamic>{
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': charName.isNotEmpty ? charName : 'My Adventure',
        'createdAt': now,
        'lastPlayedAt': now,
        'character': charMap,
        'campaignNotes': notesRaw,
        'adventureLog': <dynamic>[],
      };

      if (logRaw != null) {
        try {
          saveMap['adventureLog'] = jsonDecode(logRaw) as List;
        } catch (_) {}
      }

      await persist(GameSave.fromJson(saveMap));
    } catch (e, stack) {
      debugPrint('SaveManager.migrateIfNeeded error: $e\n$stack');
    }
  }

  /// Reads the legacy shared_preferences.json from the old "my_dm" folder.
  /// Returns null if the file doesn't exist or can't be parsed.
  static Future<Map<String, dynamic>?> _readLegacyPrefsFile() async {
    if (!Platform.isWindows) return null;
    try {
      final appData = Platform.environment['APPDATA'];
      if (appData == null) return null;
      // Try common legacy folder names in order of likelihood
      final candidates = ['my_dm', 'MyDM'];
      for (final folder in candidates) {
        final file = File('$appData\\com.mydm\\$folder\\shared_preferences.json');
        if (await file.exists()) {
          final content = await file.readAsString();
          return jsonDecode(content) as Map<String, dynamic>;
        }
      }
    } catch (_) {}
    return null;
  }

  // ── Private helpers ──────────────────────────────────────────────────────────

  static GameSave? _loadOne(SharedPreferences prefs, String id) {
    final raw = prefs.getString('$_prefix$id');
    if (raw == null) return null;
    try {
      return GameSave.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static List<String> _ids(SharedPreferences prefs) {
    final raw = prefs.getString(_listKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List).cast<String>();
    } catch (_) {
      return [];
    }
  }
}
