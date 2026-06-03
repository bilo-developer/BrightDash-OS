import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionEntry {
  final String name;
  final String executablePath;
  final DateTime savedAt;

  const SessionEntry({
    required this.name,
    required this.executablePath,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'executablePath': executablePath,
    'savedAt': savedAt.toIso8601String(),
  };

  factory SessionEntry.fromJson(Map<String, dynamic> json) => SessionEntry(
    name: json['name'] as String,
    executablePath: json['executablePath'] as String,
    savedAt: DateTime.parse(json['savedAt'] as String),
  );
}

/// Saves and restores application sessions across reboots.
/// Linux: /data/brightdash/sessions/last_session.json
/// Windows: shared_preferences fallback.
class SessionManager {
  static final SessionManager _instance = SessionManager._();
  factory SessionManager() => _instance;
  SessionManager._();

  static const _prefsKey = 'last_session';
  static const _linuxSessionFile =
      '/data/brightdash/sessions/last_session.json';

  List<SessionEntry> _lastSession = [];
  List<SessionEntry> get lastSession => List.unmodifiable(_lastSession);
  bool get hasSession => _lastSession.isNotEmpty;

  Future<void> saveSession(List<Map<String, String>> runningApps) async {
    final entries =
        runningApps
            .map(
              (app) => SessionEntry(
                name: app['name'] ?? 'Unknown',
                executablePath: app['executablePath'] ?? '',
                savedAt: DateTime.now(),
              ),
            )
            .toList();
    try {
      if (Platform.isLinux) {
        final dir = Directory('/data/brightdash/sessions');
        if (!await dir.exists()) await dir.create(recursive: true);
        await File(
          _linuxSessionFile,
        ).writeAsString(json.encode(entries.map((e) => e.toJson()).toList()));
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _prefsKey,
          json.encode(entries.map((e) => e.toJson()).toList()),
        );
      }
      debugPrint('Session saved: ${entries.length} apps');
    } catch (e) {
      debugPrint('Failed to save session: $e');
    }
  }

  Future<List<SessionEntry>> loadSession() async {
    try {
      String? content;
      if (Platform.isLinux) {
        final file = File(_linuxSessionFile);
        if (await file.exists()) content = await file.readAsString();
      } else {
        final prefs = await SharedPreferences.getInstance();
        content = prefs.getString(_prefsKey);
      }
      if (content != null) {
        final List<dynamic> decoded = json.decode(content);
        _lastSession =
            decoded
                .map((e) => SessionEntry.fromJson(e as Map<String, dynamic>))
                .toList();
      }
    } catch (e) {
      debugPrint('Failed to load session: $e');
      _lastSession = [];
    }
    return _lastSession;
  }

  Future<void> clearSession() async {
    _lastSession = [];
    try {
      if (Platform.isLinux) {
        final file = File(_linuxSessionFile);
        if (await file.exists()) await file.delete();
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_prefsKey);
      }
    } catch (_) {}
  }
}
