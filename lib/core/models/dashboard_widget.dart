import 'package:flutter/material.dart';

/// Represents a dashboard widget that can be positioned and resized
/// on the grid-based dashboard.
class DashboardWidget {
  final String id;
  final String type; // clock, shortcuts, cpu, memory, disk, notes
  String title;
  int gridX;
  int gridY;
  int gridWidth;
  int gridHeight;
  Map<String, dynamic> config;

  DashboardWidget({
    required this.id,
    required this.type,
    required this.title,
    this.gridX = 0,
    this.gridY = 0,
    this.gridWidth = 2,
    this.gridHeight = 2,
    Map<String, dynamic>? config,
  }) : config = config ?? {};

  /// Creates a copy with updated position/size for drag & resize operations.
  DashboardWidget copyWith({
    int? gridX,
    int? gridY,
    int? gridWidth,
    int? gridHeight,
    String? title,
    Map<String, dynamic>? config,
  }) {
    return DashboardWidget(
      id: id,
      type: type,
      title: title ?? this.title,
      gridX: gridX ?? this.gridX,
      gridY: gridY ?? this.gridY,
      gridWidth: gridWidth ?? this.gridWidth,
      gridHeight: gridHeight ?? this.gridHeight,
      config: config ?? this.config,
    );
  }

  /// Serializes the widget to a JSON map for persistent storage.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'gridX': gridX,
      'gridY': gridY,
      'gridWidth': gridWidth,
      'gridHeight': gridHeight,
      'config': config,
    };
  }

  /// Deserializes a widget from a JSON map loaded from storage.
  factory DashboardWidget.fromJson(Map<String, dynamic> json) {
    return DashboardWidget(
      id: json['id'] as String,
      type: json['type'] as String,
      title: json['title'] as String,
      gridX: json['gridX'] as int? ?? 0,
      gridY: json['gridY'] as int? ?? 0,
      gridWidth: json['gridWidth'] as int? ?? 2,
      gridHeight: json['gridHeight'] as int? ?? 2,
      config: (json['config'] as Map<String, dynamic>?) ?? {},
    );
  }

  /// Returns the minimum size constraints for each widget type.
  Size get minGridSize {
    switch (type) {
      case 'clock':
        return const Size(2, 2);
      case 'shortcuts':
        return const Size(2, 2);
      case 'cpu':
      case 'memory':
      case 'disk':
        return const Size(2, 2);
      case 'notes':
        return const Size(2, 2);
      case 'weather':
        return const Size(2, 2);
      default:
        return const Size(1, 1);
    }
  }

  /// Icon associated with the widget type.
  IconData get icon {
    switch (type) {
      case 'clock':
        return Icons.access_time_rounded;
      case 'shortcuts':
        return Icons.grid_view_rounded;
      case 'cpu':
        return Icons.memory_rounded;
      case 'memory':
        return Icons.storage_rounded;
      case 'disk':
        return Icons.disc_full_rounded;
      case 'notes':
        return Icons.sticky_note_2_rounded;
      case 'weather':
        return Icons.cloud_rounded;
      default:
        return Icons.widgets_rounded;
    }
  }
}
