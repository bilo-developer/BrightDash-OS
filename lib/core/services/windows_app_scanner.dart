import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../models/app_entry.dart';

/// Service responsible for scanning the Windows filesystem for installed
/// applications. It reads from Start Menu, Desktop, and common Program Files
/// directories to build a list of launchable .exe entries.
///
/// SYSTEM-LEVEL SCANNING LOGIC:
/// This class contains all the logic for discovering installed executables.
/// To expand scanning to additional directories, add paths to [_scanDirectories].
/// To add custom filters or categories, modify [_categorizeApp].
class WindowsAppScanner {
  /// Directories to scan for application shortcuts (.lnk) and executables (.exe).
  static List<String> get _scanDirectories {
    final userProfile = Platform.environment['USERPROFILE'] ?? '';
    final programData = Platform.environment['PROGRAMDATA'] ?? '';
    final appData = Platform.environment['APPDATA'] ?? '';

    return [
      // Start Menu – All Users
      p.join(programData, 'Microsoft', 'Windows', 'Start Menu', 'Programs'),
      // Start Menu – Current User
      p.join(appData, 'Microsoft', 'Windows', 'Start Menu', 'Programs'),
      // Desktop – Current User
      p.join(userProfile, 'Desktop'),
      // Desktop – Public
      r'C:\Users\Public\Desktop',
    ];
  }

  /// Scans all configured directories and returns a deduplicated list
  /// of discovered applications.
  static Future<List<AppEntry>> scanAll() async {
    final Set<String> seenPaths = {};
    final List<AppEntry> apps = [];

    for (final dirPath in _scanDirectories) {
      final dir = Directory(dirPath);
      if (!await dir.exists()) continue;

      await _scanDirectory(dir, apps, seenPaths, maxDepth: 3, currentDepth: 0);
    }

    // Sort alphabetically by name.
    apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return apps;
  }

  /// Recursively scans a directory up to [maxDepth] levels deep.
  static Future<void> _scanDirectory(
    Directory dir,
    List<AppEntry> apps,
    Set<String> seenPaths, {
    required int maxDepth,
    required int currentDepth,
  }) async {
    if (currentDepth > maxDepth) return;

    try {
      await for (final entity in dir.list(followLinks: true)) {
        if (entity is File) {
          final ext = p.extension(entity.path).toLowerCase();

          // We look for .lnk shortcuts and direct .exe files.
          if (ext == '.lnk' || ext == '.exe') {
            final name = _cleanAppName(p.basenameWithoutExtension(entity.path));

            // Skip duplicates and uninstaller entries.
            if (seenPaths.contains(entity.path.toLowerCase())) continue;
            if (_isUninstallerOrUtil(name)) continue;

            seenPaths.add(entity.path.toLowerCase());
            apps.add(
              AppEntry(
                name: name,
                executablePath: entity.path,
                category: _categorizeApp(name, entity.path),
                fallbackIcon: _getIconForCategory(
                  _categorizeApp(name, entity.path),
                ),
              ),
            );
          }
        } else if (entity is Directory) {
          await _scanDirectory(
            entity,
            apps,
            seenPaths,
            maxDepth: maxDepth,
            currentDepth: currentDepth + 1,
          );
        }
      }
    } catch (e) {
      // Permission denied or other filesystem errors – skip gracefully.
      debugPrint('Scan error in ${dir.path}: $e');
    }
  }

  /// Cleans up application names by removing version numbers and common suffixes.
  static String _cleanAppName(String name) {
    // Remove common suffixes.
    name = name.replaceAll(
      RegExp(r'\s*-\s*Shortcut$', caseSensitive: false),
      '',
    );
    name = name.replaceAll(
      RegExp(r'\s*\(\d+[- ]bit\)$', caseSensitive: false),
      '',
    );
    return name.trim();
  }

  /// Filters out uninstallers, updaters, and system utilities.
  static bool _isUninstallerOrUtil(String name) {
    final lower = name.toLowerCase();
    const filters = [
      'uninstall',
      'uninst',
      'remove',
      'setup',
      'updater',
      'update',
      'installer',
      'repair',
      'readme',
      'help',
      'license',
      'changelog',
      'crash report',
      'diagnostic',
    ];
    return filters.any((f) => lower.contains(f));
  }

  /// Assigns a category based on app name or path heuristics.
  /// Expand this method to add more granular categorization.
  static String _categorizeApp(String name, String path) {
    final lower = name.toLowerCase();
    final lowerPath = path.toLowerCase();

    if (_matchesAny(lower, [
      'chrome',
      'firefox',
      'edge',
      'opera',
      'brave',
      'vivaldi',
      'browser',
    ])) {
      return 'Browsers';
    }
    if (_matchesAny(lower, [
      'code',
      'studio',
      'intellij',
      'pycharm',
      'vim',
      'sublime',
      'notepad++',
      'atom',
      'rider',
      'webstorm',
    ])) {
      return 'Development';
    }
    if (_matchesAny(lower, [
      'discord',
      'telegram',
      'slack',
      'teams',
      'zoom',
      'skype',
      'whatsapp',
      'signal',
    ])) {
      return 'Communication';
    }
    if (_matchesAny(lower, [
      'spotify',
      'vlc',
      'media',
      'music',
      'player',
      'itunes',
      'audacity',
      'obs',
    ])) {
      return 'Media';
    }
    if (_matchesAny(lower, [
      'steam',
      'epic',
      'game',
      'riot',
      'blizzard',
      'gog',
      'origin',
    ])) {
      return 'Games';
    }
    if (_matchesAny(lower, [
      'word',
      'excel',
      'powerpoint',
      'outlook',
      'onenote',
      'office',
      'access',
      'publisher',
    ])) {
      return 'Office';
    }
    if (_matchesAny(lower, [
      'photoshop',
      'illustrator',
      'figma',
      'gimp',
      'blender',
      'paint',
      'canva',
      'inkscape',
    ])) {
      return 'Design';
    }
    if (_matchesAny(lowerPath, ['system32', 'syswow64', 'windows\\system'])) {
      return 'System';
    }
    return 'Other';
  }

  static bool _matchesAny(String value, List<String> keywords) {
    return keywords.any((k) => value.contains(k));
  }

  static IconData _getIconForCategory(String category) {
    switch (category) {
      case 'Browsers':
        return IconData(0xe321, fontFamily: 'MaterialIcons'); // language
      case 'Development':
        return IconData(0xe86f, fontFamily: 'MaterialIcons'); // code
      case 'Communication':
        return IconData(0xe0c9, fontFamily: 'MaterialIcons'); // chat
      case 'Media':
        return IconData(0xe3a1, fontFamily: 'MaterialIcons'); // music_note
      case 'Games':
        return IconData(0xea28, fontFamily: 'MaterialIcons'); // sports_esports
      case 'Office':
        return IconData(0xe873, fontFamily: 'MaterialIcons'); // description
      case 'Design':
        return IconData(0xeb3b, fontFamily: 'MaterialIcons'); // palette
      case 'System':
        return IconData(0xe8b8, fontFamily: 'MaterialIcons'); // settings
      default:
        return IconData(0xe5c3, fontFamily: 'MaterialIcons'); // apps
    }
  }
}
