import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/dashboard_widget.dart';

/// Provider managing the dashboard layout with PERSISTENT STORAGE.
/// Widget positions, sizes, and the full layout are saved to disk
/// via shared_preferences and restored on next launch.
class DashboardProvider extends ChangeNotifier {
  static const _storageKey = 'dashboard_layout';

  bool _editMode = false;
  List<DashboardWidget> _widgets = [];
  String? _draggingWidgetId;

  bool get editMode => _editMode;
  List<DashboardWidget> get widgets => _widgets;
  String? get draggingWidgetId => _draggingWidgetId;

  DashboardProvider() {
    _loadLayout();
  }

  // ─── Persistence ─────────────────────────────────────────────────────────────

  /// Loads the saved layout from shared_preferences.
  /// Falls back to the default layout if nothing is saved.
  Future<void> _loadLayout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_storageKey);

      if (jsonString != null) {
        final List<dynamic> decoded = json.decode(jsonString);
        _widgets =
            decoded
                .map((e) => DashboardWidget.fromJson(e as Map<String, dynamic>))
                .toList();
      } else {
        _initDefaultLayout();
      }
    } catch (e) {
      // If loading fails, use defaults.
      _initDefaultLayout();
    }
    notifyListeners();
  }

  /// Persists the current layout to shared_preferences.
  Future<void> _saveLayout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = json.encode(_widgets.map((w) => w.toJson()).toList());
      await prefs.setString(_storageKey, jsonString);
    } catch (e) {
      debugPrint('Failed to save dashboard layout: $e');
    }
  }

  // ─── Default Layout ──────────────────────────────────────────────────────────

  /// Sets up the default widget layout on first launch.
  void _initDefaultLayout() {
    _widgets = [
      DashboardWidget(
        id: 'clock_1',
        type: 'clock',
        title: 'System Clock',
        gridX: 0,
        gridY: 0,
        gridWidth: 2,
        gridHeight: 2,
      ),
      DashboardWidget(
        id: 'cpu_1',
        type: 'cpu',
        title: 'CPU Usage',
        gridX: 2,
        gridY: 0,
        gridWidth: 2,
        gridHeight: 2,
      ),
      DashboardWidget(
        id: 'memory_1',
        type: 'memory',
        title: 'Memory',
        gridX: 4,
        gridY: 0,
        gridWidth: 2,
        gridHeight: 2,
      ),
      DashboardWidget(
        id: 'disk_1',
        type: 'disk',
        title: 'Disk Usage',
        gridX: 0,
        gridY: 2,
        gridWidth: 2,
        gridHeight: 2,
      ),
      DashboardWidget(
        id: 'shortcuts_1',
        type: 'shortcuts',
        title: 'Quick Launch',
        gridX: 2,
        gridY: 2,
        gridWidth: 4,
        gridHeight: 2,
      ),
    ];
  }

  // ─── Edit Mode ───────────────────────────────────────────────────────────────

  /// Toggles dashboard edit mode for rearranging/adding widgets.
  /// When exiting edit mode, the layout is automatically saved.
  void toggleEditMode() {
    _editMode = !_editMode;
    if (!_editMode) {
      _saveLayout(); // Auto-save on exit from edit mode.
    }
    notifyListeners();
  }

  // ─── Widget Manipulation ─────────────────────────────────────────────────────

  /// Updates the position of a widget.
  void updateWidgetPosition(String widgetId, int newX, int newY) {
    final index = _widgets.indexWhere((w) => w.id == widgetId);
    if (index == -1) return;

    _widgets[index] = _widgets[index].copyWith(gridX: newX, gridY: newY);
    notifyListeners();
  }

  /// Resizes a widget.
  void resizeWidget(String widgetId, int newWidth, int newHeight) {
    final index = _widgets.indexWhere((w) => w.id == widgetId);
    if (index == -1) return;

    final widget = _widgets[index];
    final minSize = widget.minGridSize;

    _widgets[index] = widget.copyWith(
      gridWidth: newWidth.clamp(minSize.width.toInt(), 6),
      gridHeight: newHeight.clamp(minSize.height.toInt(), 4),
    );
    notifyListeners();
  }

  /// Reorders a widget from [oldIndex] to [newIndex] in the list.
  /// Called by the drag & drop system.
  void reorderWidget(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _widgets.length) return;
    if (newIndex < 0 || newIndex > _widgets.length) return;
    if (oldIndex == newIndex) return;

    final widget = _widgets.removeAt(oldIndex);
    // Adjust index after removal.
    final adjustedIndex = newIndex > oldIndex ? newIndex - 1 : newIndex;
    _widgets.insert(adjustedIndex.clamp(0, _widgets.length), widget);
    _saveLayout();
    notifyListeners();
  }

  /// Adds a new widget to the dashboard and saves.
  void addWidget(DashboardWidget widget) {
    _widgets.add(widget);
    _saveLayout();
    notifyListeners();
  }

  /// Removes a widget by ID and saves.
  void removeWidget(String widgetId) {
    _widgets.removeWhere((w) => w.id == widgetId);
    _saveLayout();
    notifyListeners();
  }

  /// Sets the currently dragged widget ID.
  void setDragging(String? id) {
    _draggingWidgetId = id;
    notifyListeners();
  }

  /// Resets the layout to defaults and saves.
  void resetLayout() {
    _initDefaultLayout();
    _saveLayout();
    notifyListeners();
  }

  /// Available widget types for the "Add Widget" catalog.
  static List<Map<String, dynamic>> get widgetCatalog => [
    {
      'type': 'clock',
      'title': 'System Clock',
      'icon': Icons.access_time_rounded,
    },
    {'type': 'cpu', 'title': 'CPU Monitor', 'icon': Icons.memory_rounded},
    {
      'type': 'memory',
      'title': 'Memory Monitor',
      'icon': Icons.storage_rounded,
    },
    {'type': 'disk', 'title': 'Disk Usage', 'icon': Icons.disc_full_rounded},
    {
      'type': 'shortcuts',
      'title': 'Quick Shortcuts',
      'icon': Icons.grid_view_rounded,
    },
    {'type': 'notes', 'title': 'Notes', 'icon': Icons.sticky_note_2_rounded},
  ];
}
