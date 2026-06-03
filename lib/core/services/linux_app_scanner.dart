import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../models/app_entry.dart';

/// Service responsible for scanning the Linux filesystem for installed
/// applications by reading .desktop files from standard XDG directories.
///
/// SYSTEM-LEVEL SCANNING LOGIC:
/// Reads .desktop files from /usr/share/applications, /usr/local/share/applications,
/// and ~/.local/share/applications. Parses the Desktop Entry specification
/// to extract Name, Exec, Icon, and Categories fields.
class LinuxAppScanner {
  /// Standard XDG directories containing .desktop files.
  static List<String> get _scanDirectories {
    final home = Platform.environment['HOME'] ?? '/root';
    return [
      '/usr/share/applications',
      '/usr/local/share/applications',
      p.join(home, '.local', 'share', 'applications'),
      // Flatpak and Snap application directories.
      '/var/lib/flatpak/exports/share/applications',
      p.join(
        home,
        '.local',
        'share',
        'flatpak',
        'exports',
        'share',
        'applications',
      ),
      '/snap/bin', // Snap symlinks (handled separately).
    ];
  }

  /// Scans all configured directories and returns a deduplicated list
  /// of discovered applications.
  static Future<List<AppEntry>> scanAll() async {
    final Set<String> seenNames = {};
    final List<AppEntry> apps = [];

    for (final dirPath in _scanDirectories) {
      final dir = Directory(dirPath);
      if (!await dir.exists()) continue;

      try {
        await for (final entity in dir.list(followLinks: true)) {
          if (entity is File && entity.path.endsWith('.desktop')) {
            final entry = await _parseDesktopFile(entity);
            if (entry != null &&
                !seenNames.contains(entry.name.toLowerCase())) {
              seenNames.add(entry.name.toLowerCase());
              apps.add(entry);
            }
          }
        }
      } catch (e) {
        debugPrint('Scan error in $dirPath: $e');
      }
    }

    // Sort alphabetically by name.
    apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return apps;
  }

  /// Parses a .desktop file and returns an [AppEntry] or null if invalid.
  static Future<AppEntry?> _parseDesktopFile(File file) async {
    try {
      final content = await file.readAsString();
      final lines = content.split('\n');

      String? name;
      String? exec;
      String? icon;
      String? categories;
      bool noDisplay = false;
      bool hidden = false;
      String type = '';

      bool inDesktopEntry = false;

      for (final line in lines) {
        final trimmed = line.trim();

        if (trimmed == '[Desktop Entry]') {
          inDesktopEntry = true;
          continue;
        }
        if (trimmed.startsWith('[') && trimmed != '[Desktop Entry]') {
          inDesktopEntry = false;
          continue;
        }

        if (!inDesktopEntry || trimmed.isEmpty || trimmed.startsWith('#'))
          continue;

        final eqIndex = trimmed.indexOf('=');
        if (eqIndex < 0) continue;

        final key = trimmed.substring(0, eqIndex).trim();
        final value = trimmed.substring(eqIndex + 1).trim();

        switch (key) {
          case 'Name':
            name ??= value; // Only take first Name (not localized ones).
            break;
          case 'Exec':
            exec = value;
            break;
          case 'Icon':
            icon = value;
            break;
          case 'Categories':
            categories = value;
            break;
          case 'NoDisplay':
            noDisplay = value.toLowerCase() == 'true';
            break;
          case 'Hidden':
            hidden = value.toLowerCase() == 'true';
            break;
          case 'Type':
            type = value;
            break;
        }
      }

      // Skip non-application entries, hidden entries, and uninstallers.
      if (type != 'Application') return null;
      if (noDisplay || hidden) return null;
      if (name == null || exec == null) return null;
      if (_isUninstallerOrUtil(name)) return null;

      // Clean up the Exec field (remove field codes like %f, %u, etc.).
      final cleanExec = exec.replaceAll(RegExp(r'%[fFuUdDnNickvm]'), '').trim();

      final category = _categorizeFromDesktop(categories, name);

      return AppEntry(
        name: name,
        executablePath: cleanExec,
        iconPath: icon,
        category: category,
        fallbackIcon: _getIconForCategory(category),
      );
    } catch (e) {
      debugPrint('Failed to parse ${file.path}: $e');
      return null;
    }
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
      'installer',
      'repair',
      'readme',
      'help',
      'license',
      'changelog',
    ];
    return filters.any((f) => lower.contains(f));
  }

  /// Assigns a category based on .desktop Categories field or name heuristics.
  static String _categorizeFromDesktop(String? categories, String name) {
    final cats = (categories ?? '').toLowerCase();
    final lower = name.toLowerCase();

    if (cats.contains('webbrowser') ||
        _matchesAny(lower, [
          'firefox',
          'chrome',
          'chromium',
          'brave',
          'vivaldi',
          'opera',
        ])) {
      return 'Browsers';
    }
    if (cats.contains('development') ||
        cats.contains('ide') ||
        _matchesAny(lower, [
          'code',
          'studio',
          'intellij',
          'vim',
          'neovim',
          'sublime',
          'emacs',
        ])) {
      return 'Development';
    }
    if (cats.contains('instantmessaging') ||
        cats.contains('chat') ||
        _matchesAny(lower, [
          'telegram',
          'signal',
          'discord',
          'slack',
          'whatsapp',
          'element',
        ])) {
      return 'Communication';
    }
    if (cats.contains('email') ||
        _matchesAny(lower, ['thunderbird', 'evolution', 'geary', 'mail'])) {
      return 'Email';
    }
    if (cats.contains('audio') ||
        cats.contains('video') ||
        cats.contains('player') ||
        _matchesAny(lower, ['vlc', 'spotify', 'mpv', 'audacity', 'obs'])) {
      return 'Media';
    }
    if (cats.contains('game') ||
        _matchesAny(lower, ['steam', 'lutris', 'game'])) {
      return 'Games';
    }
    if (cats.contains('office') ||
        _matchesAny(lower, ['libreoffice', 'writer', 'calc', 'impress'])) {
      return 'Office';
    }
    if (cats.contains('graphics') ||
        _matchesAny(lower, ['gimp', 'inkscape', 'blender', 'krita'])) {
      return 'Design';
    }
    if (cats.contains('system') ||
        cats.contains('settings') ||
        _matchesAny(lower, ['terminal', 'settings', 'monitor', 'htop'])) {
      return 'System';
    }
    if (cats.contains('filemanager') ||
        _matchesAny(lower, [
          'thunar',
          'nautilus',
          'dolphin',
          'files',
          'nemo',
          'pcmanfm',
        ])) {
      return 'Files';
    }
    return 'Other';
  }

  static bool _matchesAny(String value, List<String> keywords) {
    return keywords.any((k) => value.contains(k));
  }

  static IconData _getIconForCategory(String category) {
    switch (category) {
      case 'Browsers':
        return Icons.language_rounded;
      case 'Development':
        return Icons.code_rounded;
      case 'Communication':
        return Icons.chat_rounded;
      case 'Email':
        return Icons.email_rounded;
      case 'Media':
        return Icons.music_note_rounded;
      case 'Games':
        return Icons.sports_esports_rounded;
      case 'Office':
        return Icons.description_rounded;
      case 'Design':
        return Icons.palette_rounded;
      case 'System':
        return Icons.settings_rounded;
      case 'Files':
        return Icons.folder_rounded;
      default:
        return Icons.apps_rounded;
    }
  }
}
