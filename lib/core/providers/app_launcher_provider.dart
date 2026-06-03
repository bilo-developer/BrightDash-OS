import 'dart:io';
import 'package:flutter/material.dart';

import '../models/app_entry.dart';
import '../services/windows_app_scanner.dart';
import '../services/linux_app_scanner.dart';
import '../services/app_launch_service.dart';

/// Provider managing the list of discovered applications and search/filter state.
class AppLauncherProvider extends ChangeNotifier {
  List<AppEntry> _allApps = [];
  List<AppEntry> _filteredApps = [];
  String _searchQuery = '';
  String _selectedCategory = 'All';
  bool _isLoading = false;
  String? _error;

  List<AppEntry> get apps => _filteredApps;
  List<AppEntry> get allApps => _allApps;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Returns the unique set of categories found in discovered apps.
  List<String> get categories {
    final cats = _allApps.map((a) => a.category).toSet().toList()..sort();
    return ['All', ...cats];
  }

  /// Initiates a full scan of installed applications.
  /// Uses the appropriate scanner based on the current platform.
  Future<void> scanInstalledApps() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (Platform.isLinux) {
        _allApps = await LinuxAppScanner.scanAll();
      } else {
        _allApps = await WindowsAppScanner.scanAll();
      }

      // Add built-in BrightDash OS apps
      final builtInApps = [
        AppEntry(name: 'Dosyalar', executablePath: '__builtin:files', category: 'Sistem', fallbackIcon: Icons.folder_open_outlined),
        AppEntry(name: 'Terminal', executablePath: '__builtin:terminal', category: 'Sistem', fallbackIcon: Icons.terminal_outlined),
        AppEntry(name: 'Ayarlar', executablePath: '__builtin:settings', category: 'Sistem', fallbackIcon: Icons.settings_outlined),
        AppEntry(name: 'Not Defteri', executablePath: '__builtin:notepad', category: 'Araçlar', fallbackIcon: Icons.edit_note_outlined),
        AppEntry(name: 'Telefon Bağlantısı', executablePath: '__builtin:phonelink', category: 'Araçlar', fallbackIcon: Icons.phonelink_ring_outlined),
        AppEntry(name: 'Fotoğraf Görüntüleyici', executablePath: '__builtin:photos', category: 'Multimedya', fallbackIcon: Icons.photo_outlined),
        AppEntry(name: 'Video Oynatıcı', executablePath: '__builtin:video', category: 'Multimedya', fallbackIcon: Icons.play_circle_outline),
        AppEntry(name: 'Uygulama Mağazası', executablePath: '__builtin:store', category: 'Sistem', fallbackIcon: Icons.store_outlined),
      ];
      _allApps = [...builtInApps, ..._allApps];
      _applyFilters();
    } catch (e) {
      _error = 'Failed to scan applications: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Updates the search query and re-filters the app list.
  void setSearchQuery(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  /// Selects a category filter.
  void setCategory(String category) {
    _selectedCategory = category;
    _applyFilters();
    notifyListeners();
  }

  /// Launches the given application.
  Future<bool> launchApp(AppEntry app) async {
    return await AppLaunchService.launch(app.executablePath);
  }

  /// Applies search query and category filters to the full app list.
  void _applyFilters() {
    _filteredApps =
        _allApps.where((app) {
          final matchesSearch =
              _searchQuery.isEmpty ||
              app.name.toLowerCase().contains(_searchQuery.toLowerCase());
          final matchesCategory =
              _selectedCategory == 'All' || app.category == _selectedCategory;
          return matchesSearch && matchesCategory;
        }).toList();
  }
}
