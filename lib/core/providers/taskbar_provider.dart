import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Represents a running application in the taskbar.
class TaskbarApp {
  final String name;
  final IconData icon;
  final int pid;
  final DateTime startedAt;
  bool isActive;

  TaskbarApp({
    required this.name,
    required this.icon,
    required this.pid,
    required this.startedAt,
    this.isActive = false,
  });
}

/// Provider managing the taskbar state including running apps,
/// system tray info, and auto-hide behavior.
class TaskbarProvider extends ChangeNotifier {
  static const _autoHideKey = 'taskbar_auto_hide';

  final List<TaskbarApp> _runningApps = [];
  bool _autoHide = false;
  bool _isVisible = true;
  Timer? _hideTimer;
  DateTime _currentTime = DateTime.now();
  Timer? _clockTimer;

  List<TaskbarApp> get runningApps => List.unmodifiable(_runningApps);
  bool get autoHide => _autoHide;
  bool get isVisible => _isVisible;
  DateTime get currentTime => _currentTime;

  TaskbarProvider() {
    _loadSettings();
    _startClock();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _autoHide = prefs.getBool(_autoHideKey) ?? false;
    notifyListeners();
  }

  void _startClock() {
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _currentTime = DateTime.now();
      notifyListeners();
    });
  }

  // ─── Auto-Hide ──────────────────────────────────────────────────────────────

  /// Toggles auto-hide mode.
  Future<void> setAutoHide(bool value) async {
    _autoHide = value;
    if (!value) _isVisible = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoHideKey, value);
    notifyListeners();
  }

  /// Convenience toggle for auto-hide.
  void toggleAutoHide() => setAutoHide(!_autoHide);

  /// Whether the taskbar is currently hidden due to auto-hide.
  bool get isAutoHideActive => _autoHide && !_isVisible;

  /// Force-shows the taskbar (e.g. on mouse enter to hover zone).
  void showTaskbar() {
    _hideTimer?.cancel();
    _isVisible = true;
    notifyListeners();
  }

  /// Called when mouse enters the taskbar area.
  void onMouseEnter() {
    _hideTimer?.cancel();
    _isVisible = true;
    notifyListeners();
  }

  /// Called when mouse leaves the taskbar area.
  void onMouseExit() {
    if (!_autoHide) return;
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 2), () {
      _isVisible = false;
      notifyListeners();
    });
  }

  // ─── Running Apps Management ────────────────────────────────────────────────

  /// Registers a newly launched application.
  void addRunningApp({
    required String name,
    required IconData icon,
    required int pid,
  }) {
    // Avoid duplicates.
    if (_runningApps.any((a) => a.pid == pid)) return;

    _runningApps.add(
      TaskbarApp(name: name, icon: icon, pid: pid, startedAt: DateTime.now()),
    );
    notifyListeners();
  }

  /// Removes an app by PID (when it exits).
  void removeApp(int pid) {
    _runningApps.removeWhere((a) => a.pid == pid);
    notifyListeners();
  }

  /// Sets the active (focused) app.
  void setActiveApp(int pid) {
    for (final app in _runningApps) {
      app.isActive = app.pid == pid;
    }
    notifyListeners();
  }

  /// Clears all running apps.
  void clearApps() {
    _runningApps.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _clockTimer?.cancel();
    super.dispose();
  }
}
