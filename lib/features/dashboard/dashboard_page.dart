import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/providers/dashboard_provider.dart';
import '../../core/models/dashboard_widget.dart';
import 'widgets/clock_widget.dart';
import 'widgets/cpu_widget.dart';
import 'widgets/memory_widget.dart';
import 'widgets/disk_widget.dart';
import 'widgets/shortcuts_widget.dart';
import 'widgets/notes_widget.dart';
import 'widgets/add_widget_dialog.dart';

/// The main dashboard page with a customizable, drag-and-drop enabled grid.
/// In edit mode, widgets can be reordered by dragging, added via the catalog
/// dialog, or removed with the close button.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, provider, _) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with edit mode toggle.
              _DashboardHeader(
                editMode: provider.editMode,
                onToggleEdit: provider.toggleEditMode,
                onAddWidget: () => _showAddWidgetDialog(context, provider),
                onResetLayout: provider.resetLayout,
              ),
              const SizedBox(height: 20),

              // Widget grid with drag & drop.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return _DashboardGrid(
                      constraints: constraints,
                      widgets: provider.widgets,
                      editMode: provider.editMode,
                      onRemove: provider.removeWidget,
                      onReorder: provider.reorderWidget,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddWidgetDialog(BuildContext context, DashboardProvider provider) {
    showDialog(
      context: context,
      builder:
          (_) => AddWidgetDialog(
            onAdd: (type, title) {
              final id = '${type}_${DateTime.now().millisecondsSinceEpoch}';
              provider.addWidget(
                DashboardWidget(
                  id: id,
                  type: type,
                  title: title,
                  gridX: 0,
                  gridY: 0,
                ),
              );
            },
          ),
    );
  }
}

/// Dashboard header with title and action buttons.
class _DashboardHeader extends StatelessWidget {
  final bool editMode;
  final VoidCallback onToggleEdit;
  final VoidCallback onAddWidget;
  final VoidCallback onResetLayout;

  const _DashboardHeader({
    required this.editMode,
    required this.onToggleEdit,
    required this.onAddWidget,
    required this.onResetLayout,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dashboard',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              editMode
                  ? 'Drag widgets to reorder · Click × to remove'
                  : 'Your personalized system overview',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        const Spacer(),

        if (editMode) ...[
          _ActionButton(
            icon: Icons.restore_rounded,
            label: 'Reset',
            onTap: onResetLayout,
          ),
          const SizedBox(width: 8),
          _ActionButton(
            icon: Icons.add_rounded,
            label: 'Add Widget',
            gradient: LinearGradient(
              colors: [context.theme.primary, context.theme.primaryContainer],
            ),
            onTap: onAddWidget,
          ),
          const SizedBox(width: 8),
        ],

        _ActionButton(
          icon: editMode ? Icons.check_rounded : Icons.edit_rounded,
          label: editMode ? 'Done' : 'Edit Layout',
          gradient:
              editMode
                  ? LinearGradient(
                    colors: [
                      context.theme.primary,
                      context.theme.primaryContainer,
                    ],
                  )
                  : null,
          onTap: onToggleEdit,
        ),
      ],
    );
  }
}

/// Reusable action button with optional gradient.
class _ActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final LinearGradient? gradient;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.gradient,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            gradient: widget.gradient,
            color:
                widget.gradient == null
                    ? (_isHovering
                        ? context.theme.surfaceHover
                        : context.theme.surfaceMedium)
                    : null,
            borderRadius: BorderRadius.circular(context.theme.radiusSm),
            border:
                widget.gradient == null
                    ? Border.all(color: context.theme.borderSubtle)
                    : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 16, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dashboard grid with FUNCTIONAL DRAG & DROP reordering.
/// In normal mode, widgets are static. In edit mode, each widget becomes
/// a [Draggable] that can be dropped onto [DragTarget] slots to reorder.
class _DashboardGrid extends StatelessWidget {
  final BoxConstraints constraints;
  final List<DashboardWidget> widgets;
  final bool editMode;
  final ValueChanged<String> onRemove;
  final void Function(int oldIndex, int newIndex) onReorder;

  const _DashboardGrid({
    required this.constraints,
    required this.widgets,
    required this.editMode,
    required this.onRemove,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    const columns = 6;
    final cellWidth = (constraints.maxWidth - (columns - 1) * 12) / columns;
    const cellHeight = 160.0;

    return SingleChildScrollView(
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children:
            widgets.asMap().entries.map((entry) {
              final index = entry.key;
              final widget = entry.value;
              final width =
                  widget.gridWidth * cellWidth + (widget.gridWidth - 1) * 12;
              final height =
                  widget.gridHeight * cellHeight + (widget.gridHeight - 1) * 12;

              final card = SizedBox(
                width: width,
                height: height,
                child: _WidgetCard(
                  widget: widget,
                  editMode: editMode,
                  onRemove: () => onRemove(widget.id),
                ),
              );

              // In edit mode, wrap each widget in Draggable + DragTarget for reordering.
              if (editMode) {
                return DragTarget<int>(
                  onWillAcceptWithDetails: (details) => details.data != index,
                  onAcceptWithDetails: (details) {
                    onReorder(details.data, index);
                  },
                  builder: (context, candidateData, rejectedData) {
                    final isDropTarget = candidateData.isNotEmpty;
                    return LongPressDraggable<int>(
                      data: index,
                      delay: const Duration(milliseconds: 150),
                      feedback: Material(
                        color: Colors.transparent,
                        child: Opacity(
                          opacity: 0.85,
                          child: SizedBox(
                            width: width,
                            height: height,
                            child: _WidgetCard(
                              widget: widget,
                              editMode: true,
                              onRemove: () {},
                              isDragging: true,
                            ),
                          ),
                        ),
                      ),
                      childWhenDragging: SizedBox(
                        width: width,
                        height: height,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: context.theme.surfaceDark,
                            borderRadius: BorderRadius.circular(
                              context.theme.radiusMd,
                            ),
                            border: Border.all(
                              color: context.theme.accentBlue.withValues(
                                alpha: 0.2,
                              ),
                              width: 1.5,
                              strokeAlign: BorderSide.strokeAlignInside,
                            ),
                          ),
                        ),
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration:
                            isDropTarget
                                ? BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    context.theme.radiusMd + 4,
                                  ),
                                  border: Border.all(
                                    color: context.theme.accentCyan.withValues(
                                      alpha: 0.6,
                                    ),
                                    width: 2,
                                  ),
                                )
                                : null,
                        child: card,
                      ),
                    );
                  },
                );
              }

              return card;
            }).toList(),
      ),
    );
  }
}

/// A single widget card with glassmorphism border, content, and edit controls.
class _WidgetCard extends StatelessWidget {
  final DashboardWidget widget;
  final bool editMode;
  final VoidCallback onRemove;
  final bool isDragging;

  const _WidgetCard({
    required this.widget,
    required this.editMode,
    required this.onRemove,
    this.isDragging = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Widget card with glassmorphism effect.
        ClipRRect(
          borderRadius: BorderRadius.circular(context.theme.radiusMd),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color:
                    isDragging
                        ? context.theme.surfaceHighest.withOpacity(0.95)
                        : context.theme.surfaceHigh,
                borderRadius: BorderRadius.circular(context.theme.radiusMd),
                border: Border.all(
                  color:
                      editMode
                          ? context.theme.primary.withOpacity(0.4)
                          : context.theme.outlineVariant,
                  width: editMode ? 1.5 : 1,
                ),
                boxShadow: [
                  if (isDragging)
                    BoxShadow(
                      color: context.theme.primary.withOpacity(0.25),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    )
                  else
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(context.theme.radiusMd),
                child: _resolveWidgetContent(context, widget),
              ),
            ),
          ),
        ),

        // Edit mode: drag handle indicator (top-left).
        if (editMode && !isDragging)
          Positioned(
            top: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.theme.surfaceDark.withOpacity(0.8),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                Icons.drag_indicator,
                size: 16,
                color: context.theme.outline,
              ),
            ),
          ),

        // Edit mode: remove button (top-right).
        if (editMode && !isDragging)
          Positioned(
            top: 6,
            right: 6,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: context.theme.accentRed.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: context.theme.accentRed.withOpacity(0.3),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Resolves the widget type to its corresponding UI component.
  Widget _resolveWidgetContent(BuildContext context, DashboardWidget widget) {
    switch (widget.type) {
      case 'clock':
        return const ClockWidget();
      case 'cpu':
        return const CpuWidget();
      case 'memory':
        return const MemoryWidget();
      case 'disk':
        return const DiskWidget();
      case 'shortcuts':
        return const ShortcutsWidget();
      case 'notes':
        return const NotesWidget();
      default:
        return Center(
          child: Text(
            widget.title,
            style: TextStyle(color: context.theme.outline),
          ),
        );
    }
  }
}
