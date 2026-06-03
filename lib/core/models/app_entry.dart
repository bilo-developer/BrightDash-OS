import 'package:flutter/material.dart';

/// Represents an installed application discovered on the Windows system.
class AppEntry {
  final String name;
  final String executablePath;
  final String? iconPath;
  final String category;
  final DateTime? lastUsed;
  IconData fallbackIcon;

  AppEntry({
    required this.name,
    required this.executablePath,
    this.iconPath,
    this.category = 'Other',
    this.lastUsed,
    this.fallbackIcon = Icons.apps_rounded,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppEntry &&
          runtimeType == other.runtimeType &&
          executablePath == other.executablePath;

  @override
  int get hashCode => executablePath.hashCode;
}
