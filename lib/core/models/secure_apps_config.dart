import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Defines per-app security permissions.
class AppPermission {
  final String executablePath;
  final String name;
  bool sandboxRequired;
  bool networkAllowed;

  AppPermission({
    required this.executablePath,
    required this.name,
    this.sandboxRequired = true,
    this.networkAllowed = true,
  });

  Map<String, dynamic> toJson() => {
    'executablePath': executablePath,
    'name': name,
    'sandboxRequired': sandboxRequired,
    'networkAllowed': networkAllowed,
  };

  factory AppPermission.fromJson(Map<String, dynamic> json) => AppPermission(
    executablePath: json['executablePath'] as String,
    name: json['name'] as String,
    sandboxRequired: json['sandboxRequired'] as bool? ?? true,
    networkAllowed: json['networkAllowed'] as bool? ?? true,
  );
}

/// Security filtering mode for application launches.
enum FilterMode {
  whitelist, // Only listed apps can run.
  blacklist, // All apps run EXCEPT listed ones.
}

/// Manages application whitelist/blacklist security configuration.
///
/// Two modes:
/// - Whitelist: Only apps in the list can be launched.
/// - Blacklist: All apps can launch EXCEPT those in the list.
///
/// Each app entry also has per-app permissions:
/// - sandboxRequired: Force Firejail sandbox.
/// - networkAllowed: Allow network access.
class SecureAppsConfig extends ChangeNotifier {
  static const _configKey = 'secure_apps_config';
  static const _filterModeKey = 'filter_mode';

  FilterMode _filterMode = FilterMode.whitelist;
  final List<AppPermission> _appList = [];

  FilterMode get filterMode => _filterMode;
  List<AppPermission> get appList => List.unmodifiable(_appList);

  SecureAppsConfig() {
    _loadConfig();
  }

  // ─── Launch Authorization ───────────────────────────────────────────────────

  /// Checks if an app is allowed to launch based on current filter mode.
  bool isAppAllowed(String executablePath) {
    final inList = _appList.any((a) => a.executablePath == executablePath);

    switch (_filterMode) {
      case FilterMode.whitelist:
        return inList; // Only listed apps allowed.
      case FilterMode.blacklist:
        return !inList; // Listed apps blocked.
    }
  }

  /// Gets the permission config for an app (if it exists in the list).
  AppPermission? getPermission(String executablePath) {
    try {
      return _appList.firstWhere((a) => a.executablePath == executablePath);
    } catch (_) {
      return null;
    }
  }

  // ─── Configuration Management ───────────────────────────────────────────────

  /// Sets the filter mode (whitelist or blacklist).
  Future<void> setFilterMode(FilterMode mode) async {
    _filterMode = mode;
    await _saveConfig();
    notifyListeners();
  }

  /// Adds an app to the list.
  Future<void> addApp(AppPermission permission) async {
    if (_appList.any((a) => a.executablePath == permission.executablePath))
      return;
    _appList.add(permission);
    await _saveConfig();
    notifyListeners();
  }

  /// Removes an app from the list.
  Future<void> removeApp(String executablePath) async {
    _appList.removeWhere((a) => a.executablePath == executablePath);
    await _saveConfig();
    notifyListeners();
  }

  /// Updates permissions for an existing app.
  Future<void> updatePermission(
    String executablePath, {
    bool? sandbox,
    bool? network,
  }) async {
    final index = _appList.indexWhere(
      (a) => a.executablePath == executablePath,
    );
    if (index == -1) return;
    if (sandbox != null) _appList[index].sandboxRequired = sandbox;
    if (network != null) _appList[index].networkAllowed = network;
    await _saveConfig();
    notifyListeners();
  }

  /// Checks if an app is in the current list.
  bool isInList(String executablePath) {
    return _appList.any((a) => a.executablePath == executablePath);
  }

  /// Toggles an app in/out of the list.
  Future<void> toggleApp(String executablePath, String name) async {
    if (isInList(executablePath)) {
      await removeApp(executablePath);
    } else {
      await addApp(AppPermission(executablePath: executablePath, name: name));
    }
  }

  // ─── Persistence ────────────────────────────────────────────────────────────

  Future<void> _loadConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeStr = prefs.getString(_filterModeKey);
      _filterMode =
          modeStr == 'blacklist' ? FilterMode.blacklist : FilterMode.whitelist;

      final configStr = prefs.getString(_configKey);
      if (configStr != null) {
        final List<dynamic> decoded = json.decode(configStr);
        _appList.clear();
        _appList.addAll(
          decoded.map((e) => AppPermission.fromJson(e as Map<String, dynamic>)),
        );
      } else {
        _initDefaults();
      }
    } catch (e) {
      debugPrint('Failed to load secure apps config: $e');
      _initDefaults();
    }
    notifyListeners();
  }

  Future<void> _saveConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _filterModeKey,
        _filterMode == FilterMode.blacklist ? 'blacklist' : 'whitelist',
      );
      await prefs.setString(
        _configKey,
        json.encode(_appList.map((a) => a.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Failed to save secure apps config: $e');
    }
  }

  void _initDefaults() {
    _appList.clear();
    // Default whitelist for BrightDash OS.
    _appList.addAll([
      AppPermission(
        executablePath: 'telegram-desktop',
        name: 'Telegram',
        sandboxRequired: true,
        networkAllowed: true,
      ),
      AppPermission(
        executablePath: 'signal-desktop',
        name: 'Signal',
        sandboxRequired: true,
        networkAllowed: true,
      ),
      AppPermission(
        executablePath: 'firefox-esr',
        name: 'Firefox',
        sandboxRequired: true,
        networkAllowed: true,
      ),
      AppPermission(
        executablePath: 'thunderbird',
        name: 'Thunderbird',
        sandboxRequired: true,
        networkAllowed: true,
      ),
      AppPermission(
        executablePath: 'thunar',
        name: 'Dosya Yöneticisi',
        sandboxRequired: false,
        networkAllowed: false,
      ),
      AppPermission(
        executablePath: 'vivaldi-stable',
        name: 'Vivaldi Browser',
        sandboxRequired: true,
        networkAllowed: true,
      ),
      AppPermission(
        executablePath: '/usr/bin/vivaldi-stable',
        name: 'Vivaldi Browser',
        sandboxRequired: true,
        networkAllowed: true,
      ),
      AppPermission(
        executablePath: 'flameshot',
        name: 'Flameshot',
        sandboxRequired: false,
        networkAllowed: true,
      ),
      AppPermission(
        executablePath: 'detailed_ip_checker',
        name: 'IP Checker',
        sandboxRequired: false,
        networkAllowed: true,
      ),
    ]);
  }
}
